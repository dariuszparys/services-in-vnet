resource "azurerm_log_analytics_workspace" "shared" {
  name                = "${var.app_insights_name}-law"
  resource_group_name = var.resource_group_name
  location            = var.resource_group_location
  sku                 = "PerGB2018"
  retention_in_days   = 90

  tags = {
    environment = var.env_code
  }
}

resource "azurerm_application_insights" "shared" {
  name                = var.app_insights_name
  resource_group_name = var.resource_group_name
  location            = var.resource_group_location
  application_type    = "web"
  workspace_id        = azurerm_log_analytics_workspace.shared.id
  retention_in_days   = 90

  tags = {
    environment = var.env_code
  }
}
