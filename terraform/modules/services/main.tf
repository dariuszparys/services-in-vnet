resource "azurerm_service_plan" "services" {
  name                = var.app_service_plan_name
  location            = var.resource_group_location
  resource_group_name = var.resource_group_name
  os_type             = "Linux"
  sku_name            = "P1v3"

  tags = {
    environment = var.env_code
  }
}

resource "azurerm_linux_function_app" "services" {
  name                          = var.function_app_name
  location                      = var.resource_group_location
  resource_group_name           = var.resource_group_name
  service_plan_id               = azurerm_service_plan.services.id
  storage_account_name          = var.storage_account_name
  storage_account_access_key    = var.storage_account_access_key
  https_only                    = true
  public_network_access_enabled = !var.enable_vnet
  vnet_image_pull_enabled       = var.enable_vnet

  site_config {
    application_insights_connection_string = var.app_insights_connection_string
    application_insights_key               = var.app_insights_key
    application_stack {
      docker {
        registry_url      = "https://${var.container_registry_url}"
        image_name        = var.functionapp_image_name
        image_tag         = var.common_image_tag
        registry_username = var.container_registry_username
        registry_password = var.container_registry_password
      }
    }
    always_on              = true
    vnet_route_all_enabled = var.enable_vnet
  }

  app_settings = merge(
    {
      PYTHON_ENABLE_WORKER_EXTENSIONS     = "1"
      WEBSITES_ENABLE_APP_SERVICE_STORAGE = "false"
      FUNCTION_APP_EDIT_MODE              = "readOnly"
    },
    var.enable_vnet ? {
      WEBSITE_CONTENTOVERVNET = "1"
      WEBSITE_DNS_SERVER      = "168.63.129.16"
    } : {}
  )

  lifecycle {
    # The private-endpoints module manages this integration via a Swift connection.
    ignore_changes = [virtual_network_subnet_id]
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    environment = var.env_code
  }
}

resource "azurerm_linux_web_app" "services" {
  name                          = var.app_service_name
  location                      = var.resource_group_location
  resource_group_name           = var.resource_group_name
  service_plan_id               = azurerm_service_plan.services.id
  https_only                    = true
  public_network_access_enabled = !var.enable_vnet

  site_config {
    application_stack {
      docker_image_name        = "${var.appservice_image_name}:${var.common_image_tag}"
      docker_registry_url      = "https://${var.container_registry_url}"
      docker_registry_username = var.container_registry_username
      docker_registry_password = var.container_registry_password
    }
    always_on              = true
    vnet_route_all_enabled = var.enable_vnet
  }

  app_settings = {
    APPINSIGHTS_INSTRUMENTATIONKEY        = var.app_insights_key
    APPLICATIONINSIGHTS_CONNECTION_STRING = var.app_insights_connection_string
    WEBSITES_ENABLE_APP_SERVICE_STORAGE   = "false"
    WEBSITES_PORT                         = "5000"
    WEBSITE_PULL_IMAGE_OVER_VNET          = tostring(var.enable_vnet)
  }

  lifecycle {
    # The private-endpoints module manages this integration via a Swift connection.
    ignore_changes = [virtual_network_subnet_id]
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    environment = var.env_code
  }
}
