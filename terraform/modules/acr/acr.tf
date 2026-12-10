resource "azurerm_container_registry" "shared" {
  name                          = var.container_registry_name
  resource_group_name           = var.resource_group_name
  location                      = var.resource_group_location
  sku                           = "Premium"
  admin_enabled                 = true
  public_network_access_enabled = var.enable_vnet ? false : true

  identity {
    type = "SystemAssigned"
  }

  tags = {
    environment = var.env_code
  }
}

# The az acr build command can also be applied with a --no-wait option
# It is just not inserted here to have the first time experience flawless
# as the services might still wait for pulling the containers currently
# build asynchronously
resource "null_resource" "deployment" {
  provisioner "local-exec" {
    environment = {
      REGISTRY_NAME  = azurerm_container_registry.shared.name
      FUNCTION_IMAGE = "${var.functionapp_image_name}:${var.common_image_tag}"
      WEB_IMAGE      = "${var.appservice_image_name}:${var.common_image_tag}"
    }
    command = <<-EOT
      set -e
      az acr build --registry "$REGISTRY_NAME" --image "$FUNCTION_IMAGE" ../../src/call_any_url/
      az acr build --registry "$REGISTRY_NAME" --image "$WEB_IMAGE" ../../src/flask_app_service/
    EOT 
  }

  depends_on = [ azurerm_container_registry.shared ]
}
