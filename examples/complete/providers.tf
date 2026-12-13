provider "azurerm" {
  features {
    resource_group {
      # Application Insights auto-creates an untracked "Smart Detection" action group in the
      # group; without this, the disposable stack's destroy is blocked by it.
      prevent_deletion_if_contains_resources = false
    }
  }

  # azurerm 5 registers no resource providers by default, so name the ones this example needs: the
  # cluster and the scale sets, load balancer and network AKS builds for it, the registry, the
  # workspace, the Flux extension, and Azure Policy for the policy add-on and deployment safeguards.
  resource_providers_to_register = [
    "Microsoft.Compute",
    "Microsoft.ContainerRegistry",
    "Microsoft.ContainerService",
    "Microsoft.KubernetesConfiguration",
    "Microsoft.Network",
    "Microsoft.OperationalInsights",
    "Microsoft.PolicyInsights",
  ]

  storage_use_azuread = true
  use_oidc            = true
}
