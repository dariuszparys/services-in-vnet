Feature: Linux App Service deployment

  @noskip
  Scenario Outline: The dedicated service plan uses the expected location, OS and size
    Given I have azurerm_service_plan defined
    Then it must contain <attribute>
    And its value must be <value>

    Examples:
      | attribute | value      |
      | location  | westeurope |
      | os_type   | Linux      |
      | sku_name  | P1v3       |

  @noskip
  Scenario Outline: Both Linux apps enforce HTTPS
    Given I have <app> defined
    Then it must contain https_only
    And its value must be true

    Examples:
      | app                        |
      | azurerm_linux_function_app |
      | azurerm_linux_web_app      |

  @noskip
  Scenario Outline: Both apps stay warm on the dedicated plan
    Given I have <app> defined
    Then it must contain site_config
    Then it must contain always_on
    And its value must be true

    Examples:
      | app                        |
      | azurerm_linux_function_app |
      | azurerm_linux_web_app      |

  Scenario Outline: App ingress follows the deployment mode
    Given I have enable_vnet variable configured
    When its value is <vnet>
    Given I have <app> defined
    Then it must contain public_network_access_enabled
    And its value must be <public_access>

    Examples:
      | vnet  | app                        | public_access |
      | false | azurerm_linux_function_app | true          |
      | false | azurerm_linux_web_app      | true          |
      | true  | azurerm_linux_function_app | false         |
      | true  | azurerm_linux_web_app      | false         |

  Scenario Outline: The function pulls its image over the VNet when enabled
    Given I have enable_vnet variable configured
    When its value is <vnet>
    Given I have azurerm_linux_function_app defined
    Then it must contain vnet_image_pull_enabled
    And its value must be <vnet>

    Examples:
      | vnet  |
      | false |
      | true  |

  Scenario Outline: The web app pulls its image over the VNet when enabled
    Given I have enable_vnet variable configured
    When its value is <vnet>
    Given I have azurerm_linux_web_app defined
    Then it must contain app_settings
    Then it must contain WEBSITE_PULL_IMAGE_OVER_VNET
    And its value must be <vnet>

    Examples:
      | vnet  |
      | false |
      | true  |
