output "resource_group_created" {
  description = "Name of the resource group created and used for provisioning"
  value       = azurerm_resource_group.this.name
}

locals {
  function_entrypoint = var.enable_vnet ? "http://${module.appgateway[0].public_entry_ip}" : "https://${module.services[0].functionapp_url}"
}

output "test_call" {
  description = "Sample request through the public function or the VNet application gateway"
  value       = "${local.function_entrypoint}/api/goto?url=https://${module.services[0].appservice_url}"
}

output "function_app_endpoint" {
  description = "Id of the app service"
  value       = module.services[0].functionapp_url
}

output "app_service_endpoint" {
  description = "Url of the app service"
  value       = module.services[0].appservice_url
}
