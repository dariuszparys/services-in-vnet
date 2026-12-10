Feature: Azure Container Registry Deployment

  Scenario: Ensure Premium SKU is installed
    Given I have azurerm_container_registry defined
    Then it must contain SKU
    And its value must be Premium

  Scenario: Ensure Location is in West Europe
    Given I have azurerm_container_registry defined
    Then it must contain location
    And its value must be westeurope

  Scenario: Ensure that admin access is enabled
    Given I have azurerm_container_registry defined
    When it contains admin_enabled
    Then its value must be true

  Scenario Outline: Public registry access follows the deployment mode
    Given I have enable_vnet variable configured
    When its value is <vnet>
    Given I have azurerm_container_registry defined
    Then it must contain public_network_access_enabled
    And its value must be <public_access>

    Examples:
      | vnet  | public_access |
      | false | true          |
      | true  | false         |
