# Who can sign in to an AKS cluster, and from where. In an HCP Terraform or Terraform Enterprise policy set
# these policies check every azurerm_kubernetes_cluster in a plan, whichever module or resource block it comes from.
policy {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = ">= 5.0.0, < 6.0.0"
    }
  }
}

resource_policy "azurerm_kubernetes_cluster" "local_accounts_off" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.local_account_disabled == true
    error_message = "Set local_account_disabled to true, so that nobody can use the shared admin certificate and everybody signs in with Microsoft Entra ID. A cluster with no azure_active_directory_role_based_access_control block needs one too, or nobody can sign in."
  }
}

resource_policy "azurerm_kubernetes_cluster" "kubernetes_rbac_on" {
  enforcement_level = "advisory"

  enforce {
    condition     = attrs.role_based_access_control_enabled == true
    error_message = "Set role_based_access_control_enabled to true, so that Kubernetes checks what each user and workload may do. Changing it on an existing cluster replaces the cluster."
  }
}

resource_policy "azurerm_kubernetes_cluster" "azure_rbac_on" {
  enforcement_level = "advisory"

  enforce {
    condition     = core::anytrue([for entra in attrs.azure_active_directory_role_based_access_control : entra.azure_rbac_enabled == true])
    error_message = "Set azure_rbac_enabled to true in azure_active_directory_role_based_access_control (azure_active_directory_rbac in the Libre DevOps module), so that access to the cluster is given with Azure role assignments. Ignore this if you give Entra ID groups access with Kubernetes role bindings."
  }
}

# The module leaves the API server open to every address, because it cannot know yours. Its README asks
# you to close it on any real cluster.
resource_policy "azurerm_kubernetes_cluster" "api_server_not_open" {
  enforcement_level = "advisory"

  locals {
    # A range that ends in /0 is every address, so it limits nobody.
    limited_to_ranges = core::anytrue([
      for profile in attrs.api_server_access_profile :
      profile.authorized_ip_ranges != null ? core::length(profile.authorized_ip_ranges) > 0 && core::alltrue([for range in profile.authorized_ip_ranges : !core::endswith(range, "/0")]) : false
    ])
  }

  enforce {
    condition     = core::anytrue([attrs.private_cluster_enabled == true, local.limited_to_ranges])
    error_message = "Set authorized_ip_ranges in api_server_access_profile (api_server_authorized_ip_ranges in the Libre DevOps module), so that the API server does not answer the whole internet. Or set private_cluster_enabled to true, which replaces an existing cluster. Ignore this for a short-lived test cluster."
  }
}
