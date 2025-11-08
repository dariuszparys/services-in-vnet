output "app_insights_id" {
  description = "Id of application insights"
  value       = azurerm_application_insights.shared.id
}

output "instrumentation_key" {
  description = "Instrumentation key of application insights"
  value       = azurerm_application_insights.shared.instrumentation_key
  sensitive   = true
}

output "connection_string" {
  description = "Connection string of application insights"
  value       = azurerm_application_insights.shared.connection_string
  sensitive   = true
}