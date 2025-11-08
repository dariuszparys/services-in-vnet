output "app_service_plan_id" {
  description = "Id of the service plan"
  value       = azurerm_service_plan.services.id
}

output "functionapp_id" {
  description = "Id of the function app"
  value       = azurerm_linux_function_app.services.id
}

output "functionapp_url" {
  description = "Url of the function app"
  value       = azurerm_linux_function_app.services.default_hostname
}

output "appservice_id" {
  description = "Id of the app service"
  value       = azurerm_linux_web_app.services.id
}

output "appservice_url" {
  description = "Url of the app service"
  value       = azurerm_linux_web_app.services.default_site_hostname
}
