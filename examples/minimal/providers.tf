provider "azurerm" {
  features {}

  # azurerm 5 registers no resource providers by default, so name the ones this example needs: the
  # cluster, and the scale sets, load balancer and network AKS builds for it.
  resource_providers_to_register = [
    "Microsoft.Compute",
    "Microsoft.ContainerService",
    "Microsoft.Network",
  ]

  storage_use_azuread = true
  use_oidc            = true
}
