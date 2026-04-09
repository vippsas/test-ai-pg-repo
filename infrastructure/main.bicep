// this is an example bicep file. You will need to create your own bicep file to deploy your own resources.
// For more information on how to create a bicep file, see https://vippstech.no/docs/default/Component/azure-templates
// if you do not require any Azure resources, please delete.

param storageAccountName string = take('str${uniqueString(resourceGroup().id)}', 20) // max 24 chars unique name within a resource group
param resourceLocation string = resourceGroup().location
param date string = utcNow('yyyy-MM-dd')

var tags = {
  owner: 'team-devex-and-ai-lab'
  'last-review': date
  environment: 'test'
  'personal-data': 'no'
  repo: 'https://github.com/vippsas'
}

module myStorage 'br:acrvippsakscmn.azurecr.io/vipps/vce/modules/vipps-storage:2022-06-29' = {
  name: toLower(storageAccountName) // storage account names must be lowercase
  params: {
    location: resourceLocation
    env: 'uat'
    tags: tags
  }
}
