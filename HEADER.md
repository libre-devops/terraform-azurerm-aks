<!--
  Keep the title and badges OUTSIDE the centered <div>: the Terraform Registry's markdown renderer
  does not parse markdown inside an HTML block, so a # heading or [![badge]] in the div renders as
  literal text on the registry. Only the logo (HTML) goes in the div.
-->
<div align="center">
  <a href="https://libredevops.org">
    <picture>
      <source media="(prefers-color-scheme: dark)" srcset="https://libredevops.org/assets/libre-devops-white.png">
      <img alt="Libre DevOps" src="https://libredevops.org/assets/libre-devops-black.png" width="300">
    </picture>
  </a>
</div>

# Terraform Azure Kubernetes Service

An Azure Kubernetes Service (AKS) cluster with secure defaults, additional node pools, and opt-in
add-ons: registry attach, cluster extensions, Flux, trusted access and deployment safeguards.

[![CI](https://github.com/libre-devops/terraform-azurerm-aks/actions/workflows/ci.yml/badge.svg)](https://github.com/libre-devops/terraform-azurerm-aks/actions/workflows/ci.yml)
[![Release](https://img.shields.io/github/v/release/libre-devops/terraform-azurerm-aks?sort=semver&label=release)](https://github.com/libre-devops/terraform-azurerm-aks/releases/latest)
[![Terraform Registry](https://img.shields.io/badge/registry-libre--devops-7B42BC?logo=terraform&logoColor=white)](https://registry.terraform.io/namespaces/libre-devops)
[![License](https://img.shields.io/github/license/libre-devops/terraform-azurerm-aks)](./LICENSE)

---

## Overview

```hcl
module "aks" {
  source  = "libre-devops/aks/azurerm"
  version = "~> 5.0"

  resource_group_id = module.rg.ids["rg-ldo-uks-dev-001"]
  location          = "uksouth"
  tags              = module.tags.tags

  name = "aks-ldo-uks-dev-001"

  default_node_pool = { vm_size = "Standard_D2s_v6", node_count = 1 }
}
```

That call stands up a Standard-tier cluster with a system-assigned identity, Azure CNI, and a
secure posture the provider does not give you by default: the **local admin account is disabled**,
**Azure AD RBAC** is on (with the tenant defaulted for you), and **Kubernetes RBAC** is on. Every
default has an explicit override, and preconditions stop you shipping an unreachable cluster (for
example the local account off with no Azure AD).

- **One cluster per call, node pools as a map.** AKS is a heavyweight singleton, so the cluster
  is top-level (no tangled map-of-clusters); additional user node pools are a `node_pools` map.
  Keep the system pool for system pods with `only_critical_addons_enabled` and put workloads on a
  user pool.
- **Attach your registries.** Pass `attached_acr_ids` and the module grants the kubelet identity
  `AcrPull` on each, so nodes pull images without a pull secret (the Terraform equivalent of
  `az aks update --attach-acr`). It composes directly with `libre-devops/azure-container-registry`.
- **Secure defaults, security add-ons one line away.** `api_server_authorized_ip_ranges` locks
  the API server, `private_cluster_enabled` removes the public endpoint, and
  `microsoft_defender_log_analytics_workspace_id` turns on Defender for Containers. Workload
  identity is a flag pair (`oidc_issuer_enabled` + `workload_identity_enabled`).
- **The add-ons that earn their place, trivial to enable.** `key_vault_secrets_provider` (the
  CSI driver), `oms_agent` (Container Insights), `azure_policy_enabled` (Gatekeeper),
  `cluster_extensions` (a map, e.g. Flux or Dapr), `flux_configurations` (GitOps, pairs with the
  flux extension), `trusted_access_role_bindings` (grant Backup or ML access), and
  `deployment_safeguard` (best-practice enforcement).
- **Always an identity.** The cluster gets a system-assigned identity unless `identity` brings a
  user-assigned one: `identity = { type = "UserAssigned", identity_ids = [...] }`. A cluster must
  have an identity, so `{ type = "None" }` is refused, and azurerm takes one identity type on a
  cluster, so `"SystemAssigned, UserAssigned"` is refused too. `identity_principal_ids` gives the
  control plane and kubelet principal ids.
- **Deliberately out of scope.** Fleet management (multi-cluster orchestration) belongs in its
  own module, not here.

## Upgrading from 5.0.x to 5.1.0

The cluster identity takes the same input shape as every other libre-devops module. The default
does not change: a cluster that leaves `identity` unset keeps its system-assigned identity, and the
plan shows no change to it.

- `identity.type` is now required when `identity` is set, so `identity = {}`, which meant
  SystemAssigned in 5.0.x, is now refused: leave `identity` unset instead. `identity` now defaults
  to `null`.
- 5.1.0 checks at plan time what the provider or Azure refused at apply: `identity.type` must be
  `SystemAssigned` or `UserAssigned`, and `identity_ids` is required for `UserAssigned` and not
  allowed for `SystemAssigned`.

## Upgrading from 4.x

This release needs azurerm `>= 5.0.0, < 6.0.0`. azurerm 5 registers no resource providers by
default, so the calling stack's provider block should list what it needs: at least
`Microsoft.ContainerService`, plus `Microsoft.KubernetesConfiguration` for `cluster_extensions` and
`flux_configurations` (the examples list theirs).

No input changes. Two azurerm 5 changes touch the cluster, and the module keeps both as they were:

- `node_provisioning_profile` is now required. The module sends `mode = "Manual"`, the API's default
  and what every cluster it made already has, so node pools still come only from
  `default_node_pool` and `node_pools`.
- `oidc_issuer_enabled` now defaults to `true` in the provider. The module has always passed its own
  value (`false` unless you set it), so nothing changes. Only a caller passing `null` explicitly gets
  the provider's new default; the module does not turn that `null` into `false`, because turning the
  issuer off on a cluster where Azure had turned it on would replace the cluster.

The `kubelet_config` and `linux_os_config` renames and removals in azurerm 5 do not apply: the
module sets neither block.

## Examples

- [`examples/minimal`](./examples/minimal) - a single-node secure-default cluster, applied and
  destroyed in CI.
- [`examples/complete`](./examples/complete) - a critical-addons system pool plus an autoscaling
  user pool, the Flux extension, Container Insights, the Key Vault CSI driver, workload identity,
  the image cleaner, and a scheduled auto-upgrade window.

## Terraform policy

[`policies`](./policies) holds [Terraform policies](https://developer.hashicorp.com/terraform/policy) for
the resources this module manages. In an HCP Terraform or Terraform Enterprise policy set they check
every plan, whichever module or resource block a resource comes from.

| Policy | Resource | What it asks for |
|--------|----------|------------------|
| `local_accounts_off` | `azurerm_kubernetes_cluster` | Set `local_account_disabled` to true, so that nobody can use the shared admin certificate and everybody signs in with Microsoft Entra ID. A cluster with no `azure_active_directory_role_based_access_control` block needs one too, or nobody can sign in. |
| `kubernetes_rbac_on` | `azurerm_kubernetes_cluster` | Set `role_based_access_control_enabled` to true, so that Kubernetes checks what each user and workload may do. Changing it on an existing cluster replaces the cluster. |
| `azure_rbac_on` | `azurerm_kubernetes_cluster` | Set `azure_rbac_enabled` to true in `azure_active_directory_role_based_access_control` (`azure_active_directory_rbac` in the Libre DevOps module), so that access to the cluster is given with Azure role assignments. Ignore this if you give Entra ID groups access with Kubernetes role bindings. |
| `api_server_not_open` | `azurerm_kubernetes_cluster` | Set `authorized_ip_ranges` in `api_server_access_profile` (`api_server_authorized_ip_ranges` in the Libre DevOps module), so that the API server does not answer the whole internet. Or set `private_cluster_enabled` to true, which replaces an existing cluster. Ignore this for a short-lived test cluster. |

They warn and never stop a run, and the module works the same without them. To use them, copy the
folder at a release tag into the repository behind your policy set, and raise `enforcement_level` on
the ones that should stop a run. They need Terraform 1.17 or later. `just policy` checks them with
[`tfpolicy`](https://developer.hashicorp.com/terraform/policy/install), and the
[Terraform policy standards](https://libredevops.org/docs/documents/terraform-policy-standards) say how
they are written.

## Security scan exceptions

This module is scanned with [Trivy](https://github.com/aquasecurity/trivy); HIGH and CRITICAL
findings fail the build. Any waiver is a deliberate, reviewed decision, never a way to quiet a
finding that should be fixed. Waivers live in [`.trivyignore.yaml`](./.trivyignore.yaml) (the
machine-applied source of truth, passed to Trivy with `--ignorefile`) and are mirrored in the table
below so the reason is auditable.

| Trivy ID | Resource | Finding | Justification |
|----------|----------|---------|---------------|
| AVD-AZU-0041 | cluster | API server not limited to authorised IP ranges | Limiting the API server to specific IP ranges is caller topology, not something a general-purpose module can hardcode: the allowed CIDRs depend on where your operators and CI reach the cluster from. The module exposes api_server_authorized_ip_ranges for exactly this, and private_cluster_enabled removes the public endpoint entirely; the examples leave the API server open only so they can be applied from ephemeral CI runners. Set one of those inputs for any real cluster. |

To add an exception: add an entry to `.trivyignore.yaml` (`id`, optional `paths` to scope it, and a
`statement` recording why), then add a matching row here. Where the finding is out of this module's
scope, point the justification at the Libre DevOps module that does address it (for example the
private-endpoint module). Both the file and this table are reviewed in the pull request.
