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

locals {
  appSettingsDefault = {
    APPINSIGHTS_INSTRUMENTATIONKEY          = var.app_insights_key
    APPLICATIONINSIGHTS_CONNECTION_STRING   = "InstrumentationKey=${var.app_insights_key}"
    https_only                              = true
    DOCKER_REGISTRY_SERVER_URL              = var.container_registry_url
    DOCKER_REGISTRY_SERVER_USERNAME         = var.container_registry_username
    DOCKER_REGISTRY_SERVER_PASSWORD         = var.container_registry_password
    PYTHON_ENABLE_WORKER_EXTENSIONS         = "1"
    WEBSITES_ENABLE_APP_SERVICE_STORAGE     = false
    FUNCTION_APP_EDIT_MODE                  = "readOnly"
  }

  appSettingsPlusVnet = {
    WEBSITE_CONTENTOVERVNET                 = "1"
    WEBSITE_DNS_SERVER                      = "168.63.129.16" // this is Azure DNS service for private zones
    WEBSITE_VNET_ROUTE_ALL                  = "1"
  }
}

resource "azurerm_linux_function_app" "services" {
  name                       = var.function_app_name
  location                   = var.resource_group_location
  resource_group_name        = var.resource_group_name
  service_plan_id            = azurerm_service_plan.services.id
  storage_account_name       = var.storage_account_name
  storage_account_access_key = var.storage_account_access_key
  https_only                 = true

  site_config {
    application_stack {
      docker {
        registry_url = "https://${var.container_registry_url}"
        image_name   = var.functionapp_image_name
        image_tag    = var.common_image_tag
        registry_username = var.container_registry_username
        registry_password = var.container_registry_password
      }
    }
    pre_warmed_instance_count = 1
    always_on = true
    vnet_route_all_enabled = var.enable_vnet
  }

  app_settings = (
                  var.enable_vnet
                    ? merge(local.appSettingsDefault, local.appSettingsPlusVnet)
                    : local.appSettingsDefault
                 )

  identity {
    type = "SystemAssigned"
  }

  tags = {
    environment = var.env_code
  }
}

resource "azurerm_linux_web_app" "services" {
  name                = var.app_service_name
  location            = var.resource_group_location
  resource_group_name = var.resource_group_name
  service_plan_id     = azurerm_service_plan.services.id
  https_only          = true

  site_config {
    application_stack {
      docker_image_name   = "${var.container_registry_url}/${var.appservice_image_name}:${var.common_image_tag}"
      docker_registry_url = "https://${var.container_registry_url}"
      docker_registry_username = var.container_registry_username
      docker_registry_password = var.container_registry_password
    }
    always_on = true
    vnet_route_all_enabled = var.enable_vnet
  }

  app_settings = {
    APPINSIGHTS_INSTRUMENTATIONKEY        = var.app_insights_key
    APPLICATIONINSIGHTS_CONNECTION_STRING = "InstrumentationKey=${var.app_insights_key}"
    WEBSITES_ENABLE_APP_SERVICE_STORAGE   = "false"
  }

  identity {
    type = "SystemAssigned"
  }

  tags = {
    environment = var.env_code
  }
}
