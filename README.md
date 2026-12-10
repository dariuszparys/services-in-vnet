# Private Intra-VNet App Services communication secured by Private Endpoints and App Gateway using Terraform

[![CI](https://github.com/dariuszparys/services-in-vnet/actions/workflows/validate-terraform.yml/badge.svg)](https://github.com/dariuszparys/services-in-vnet/actions/workflows/validate-terraform.yml)

This sample demonstrates how to publish an Azure Function App and an Azure Web App
into a VNet and lock them down through an Azure Application Gateway, so the communication
between both services stays inside the VNet.

The following diagram shows the various components used in this demo

![VNet overview](docs/assets/vnet-overview.png)

The request / response flow demonstrates the simplified flow of the components involved

![Simple Flow](docs/assets/simple-flow.png)

1. Through a public endpoint a client queries the Azure Function App
2. The Application Gateway delegates the request to the backend pool which is pointing
to the private endpoint of the Azure Function App
3. The Azure Function App calls into the VNet through the private link to access
the private endpoint of the Azure App Service Web App

## Deploy the sample

For an existing deployment, migrate its Terraform state before applying this version. [Upgrade an existing deployment](docs/upgrade-azurerm-4.md)

For a new deployment, first create the registry and build the sample images while the registry is publicly reachable. Then enable the VNet to restrict access.

Sign in to the Azure CLI and select the subscription for Terraform and the image builds. AzureRM 4 requires an explicit subscription ID.

```bash
az login
az account set --subscription '<subscription ID>'
export ARM_SUBSCRIPTION_ID="$(az account show --query id --output tsv)"
```

### Terraform Compliance Testing

In the directory `terraform/features` you'll find [Terraform Compliance](https://terraform-compliance.com)
tests which are executed against a terraform plan. In order to run those test you need to
install terraform compliance in your python environment

`pip install terraform-compliance`

### Terraform apply without VNet

Running the following commands

```bash
cd terraform/Provision-VNet-Infrastructure
terraform init
terraform plan -out=plan.tfplan
terraform apply plan.tfplan
```

will provision the following components

- Azure Container Registry with managed identity
- Azure Log Analytics Workspace
- Azure Application Insights (workspace-based)
- Azure App Service Plan with PremiumV3 P1v3 SKU
- Azure Linux Function App running a Functions 4 container with HTTPS enforcement
- Azure Linux Web App with HTTPS enforcement
- Azure Storage Account with security best practices (TLS 1.2+, HTTPS-only)

### Terraform apply with VNet

Once it was deployed without VNet a second terraform plan with the proper
variable definition can be triggered in order to lock down the resources into
a VNet and make them only accessible through the Application Gateway Public 
endpoint.

To enable the VNet simply run

```bash
terraform plan -out=plan.tfplan -var='enable_vnet=true'
terraform apply plan.tfplan
```

and it will provision in addition the following components

- Azure Virtual Network
- Azure Application Gateway (Standard_v2)

Keep `enable_vnet = true` in the deployment’s Terraform variable file for subsequent plans.

#### Optional Testing Step for None VNet and VNet

If you want to execute the terraform compliance tests before applying the plan enter

`terraform-compliance -p plan.tfplan -f ../features/`

The test suite will run. Expect skipping tests for none VNet plan.

## Deployment artifacts

The deployment provisions two applications into the VNet. During the terraform run
those applications are build into containers and pushed to the Azure Container
Registry. Those container images are referenced by the corresponding services.

### call_any_url (Azure Function App)

The service has one function endpoint with the name `goto`. In order to call it you
have to provide an `url` parameter. The provided url will be used to request the
reponse of the endpoint.

### flask_app_service (Azure App Service Web App)

This services just return the current operating system running on via its root path

## Test the Application

After the apply, run the following command from `terraform/Provision-VNet-Infrastructure`. The function calls the web app, which returns its operating system.

```bash
curl --fail --show-error "$(terraform output -raw test_call)"
```

With `enable_vnet = false`, the output uses the function’s public HTTPS endpoint. With `enable_vnet = true`, it uses the gateway’s public HTTP listener. The gateway forwards the request over HTTPS to the function’s private endpoint, and the function calls the web app through its private endpoint.

## Service authentication

The function and web app pull their container images with the registry admin username and password. The function connects to its storage account with an account key. Both apps have system-assigned managed identities. Terraform state contains the credentials and should be stored with restricted access.

## Terraform Version Requirements

- Terraform >= 1.0
- AzureRM Provider ~> 4.9.0

## References

This sample application is based on the result of a customer engagement. It is simplified
and provides key learnings for implementing secure Azure PaaS services in VNets.

It was also inspired by https://github.com/Humoiz/azureml-terraform-template
