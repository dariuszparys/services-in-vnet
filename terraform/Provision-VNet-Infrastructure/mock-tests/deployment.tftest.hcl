mock_provider "azurerm" {
  mock_resource "azurerm_linux_function_app" {
    override_during = plan
    defaults = {
      default_hostname = "demo-function.azurewebsites.net"
    }
  }

  mock_resource "azurerm_linux_web_app" {
    override_during = plan
    defaults = {
      default_hostname = "demo-web.azurewebsites.net"
    }
  }

  mock_resource "azurerm_public_ip" {
    override_during = plan
    defaults = {
      ip_address = "192.0.2.1"
    }
  }
}

run "deployment" {
  command = plan

  assert {
    condition = alltrue([
      for count in [length(module.vnet), length(module.private_endpoints), length(module.appgateway)] :
      count == (var.enable_vnet ? 1 : 0)
    ])
    error_message = "The VNet, private endpoints and gateway modules must be present only in VNet mode."
  }

  assert {
    condition = output.test_call == (var.enable_vnet
      ? "http://192.0.2.1/api/goto?url=https://demo-web.azurewebsites.net"
      : "https://demo-function.azurewebsites.net/api/goto?url=https://demo-web.azurewebsites.net"
    )
    error_message = "The sample URL must use the gateway in VNet mode and the function hostname in public mode."
  }
}
