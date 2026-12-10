# Upgrade an existing deployment to AzureRM 4.9

The service plan, function and web app keep their Azure IDs. Their Terraform resource types change. Import the existing objects under their new addresses before applying the upgrade. If your state already contains all three new resource types, keep a backup and follow the image and VNet connection steps below. A fresh deployment can start directly with the [deployment instructions](../README.md#deploy-the-sample).

## Record the existing deployment

Start with the **old configuration and provider** in `terraform/Provision-VNet-Infrastructure`. Pause CI applies and coordinate with anyone using this state until migration is complete. Use the same backend, workspace, Azure subscription and Terraform variable values throughout. In particular, keep `enable_vnet = true` for an existing VNet deployment. If you normally supply values on the command line, put them in the deployment’s local `terraform.tfvars` or pass the same variable file to each import and plan.

The following Bash commands use `jq`. They save the state and the three Azure resource IDs to a private directory. Keep this directory available across the upgrade. The state contains credentials.

```bash
set -euo pipefail
terraform init
terraform workspace show
umask 077
backup_dir=$(mktemp -d)
terraform state pull > "$backup_dir/before.tfstate"
```

For the legacy resource types, extract the IDs using the old provider schema.

```bash
terraform show -json "$backup_dir/before.tfstate" | jq -e '
  .values.root_module.child_modules[]
  | select(.address == "module.services[0]") | .resources
  | map({key: .type, value: .values.id}) | from_entries
  | select(.azurerm_app_service_plan and .azurerm_function_app and .azurerm_app_service)
' > "$backup_dir/services.json"
cat "$backup_dir/services.json"
```

Check that all three IDs belong to the intended subscription, resource group and deployment. Keep the existing random suffix and all other state entries.

## Build the replacement images

Switch to the updated code in the same deployment working directory, retaining the state, backend settings and variable files. Set `ARM_SUBSCRIPTION_ID` as shown in the [deployment instructions](../README.md#deploy-the-sample). Run `terraform init` with the updated lock file and verify `terraform workspace show` again.

The original deployment builds images once. An existing registry still contains the Functions 3 image. Build and push both images under a fresh tag before changing the apps. For a private registry, run these commands from a Docker builder that resolves the registry’s private DNS names and can reach its private endpoint. Sign in with an account that can push to the registry.

From the updated repository root, substitute your existing registry name and repository names (the sample defaults are shown).

```bash
registry_name='<existing ACR name>'
image_tag="upgrade-$(git rev-parse --short HEAD)"
login_server=$(az acr show --name "$registry_name" --query loginServer --output tsv)
az acr login --name "$registry_name"
docker buildx build --platform linux/amd64 --push \
  --tag "$login_server/functionapp:$image_tag" src/call_any_url
docker buildx build --platform linux/amd64 --push \
  --tag "$login_server/appservice:$image_tag" src/flask_app_service
```

Set `common_image_tag` to the pushed tag in the deployment’s variable file. Both apps use this variable. Return to `terraform/Provision-VNet-Infrastructure` and use the backup directory from the first step.

## Rebind the existing apps and plan

Each `state rm` releases a Terraform binding and leaves its Azure object running. Complete the imports before running an apply. [AzureRM migration guide](https://registry.terraform.io/providers/hashicorp/azurerm/4.9.0/docs/guides/migrating-from-deprecated-resources)

```bash
plan_id=$(jq -er '.azurerm_app_service_plan | sub("/serverfarms/"; "/serverFarms/"; "i")' "$backup_dir/services.json")
function_id=$(jq -er .azurerm_function_app "$backup_dir/services.json")
web_id=$(jq -er .azurerm_app_service "$backup_dir/services.json")

terraform state rm \
  'module.services[0].azurerm_app_service_plan.services' \
  'module.services[0].azurerm_function_app.services' \
  'module.services[0].azurerm_app_service.services'
terraform import 'module.services[0].azurerm_service_plan.services' "$plan_id"
terraform import 'module.services[0].azurerm_linux_function_app.services' "$function_id"
terraform import 'module.services[0].azurerm_linux_web_app.services' "$web_id"
```

If an import is interrupted, run `terraform state list` and resume at the first missing binding using the saved IDs. After a partial migration, use the backup taken before the first removal and import only the objects still missing from state.

On a VNet deployment upgraded from the original sample, the existing function integration keeps the address `module.private_endpoints[0].azurerm_app_service_virtual_network_swift_connection.apps_vnet`. Terraform adds a web app connection. If you applied the intermediate PR revision and `terraform state list` shows `function_app_vnet` in place of `apps_vnet`, move that binding before planning. A public deployment has neither connection.

```bash
terraform state mv \
  'module.private_endpoints[0].azurerm_app_service_virtual_network_swift_connection.function_app_vnet' \
  'module.private_endpoints[0].azurerm_app_service_virtual_network_swift_connection.apps_vnet'
```

Run `terraform plan -out=upgrade.tfplan` and inspect the proposed actions. The plan should retain the existing plan, apps and function VNet connection. Expected changes include the P1v3 SKU, new container tags and the Log Analytics workspace. For a VNet deployment, check the new web app VNet connection and gateway HTTPS backend. If the plan proposes deleting or replacing existing infrastructure, resolve the resource address, input or provider difference before continuing. Apply the reviewed plan with `terraform apply upgrade.tfplan` and [test the application](../README.md#test-the-application).
