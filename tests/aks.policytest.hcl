policytest {
  targets = ["aks.policy.hcl"]
}

# What the module builds when only the required inputs are given, plus the address ranges that its
# README asks for.
resource "azurerm_kubernetes_cluster" "module_defaults_with_ip_ranges" {
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24"] }]
  }
}

# A private cluster has no public endpoint, so it needs no address ranges.
resource "azurerm_kubernetes_cluster" "private_cluster" {
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = true
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = []
  }
}

resource "azurerm_kubernetes_cluster" "local_accounts_on" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = false
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24"] }]
  }
}

# Azure keeps local accounts on when the argument is left out.
resource "azurerm_kubernetes_cluster" "local_accounts_left_out" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = null
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24"] }]
  }
}

resource "azurerm_kubernetes_cluster" "kubernetes_rbac_off" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = false
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24"] }]
  }
}

resource "azurerm_kubernetes_cluster" "azure_rbac_off" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = false }]
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24"] }]
  }
}

resource "azurerm_kubernetes_cluster" "azure_rbac_left_out" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = null }]
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24"] }]
  }
}

resource "azurerm_kubernetes_cluster" "no_entra_integration" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = []
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24"] }]
  }
}

# What the module builds when no address ranges are given.
resource "azurerm_kubernetes_cluster" "api_server_open" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = []
  }
}

resource "azurerm_kubernetes_cluster" "address_ranges_empty" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = [{ authorized_ip_ranges = [] }]
  }
}

# A profile that only turns on virtual network integration limits nobody.
resource "azurerm_kubernetes_cluster" "address_ranges_left_out" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = [{ authorized_ip_ranges = null }]
  }
}

# One range that covers every address undoes the others.
resource "azurerm_kubernetes_cluster" "address_ranges_cover_everybody" {
  expect_failure = true
  attrs = {
    local_account_disabled                           = true
    role_based_access_control_enabled                = true
    private_cluster_enabled                          = false
    azure_active_directory_role_based_access_control = [{ azure_rbac_enabled = true }]
    api_server_access_profile                        = [{ authorized_ip_ranges = ["203.0.113.0/24", "0.0.0.0/0"] }]
  }
}
