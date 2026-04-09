// Example Bicep file. Update or delete if you do not need Azure resources.
// See https://vippstech.no/docs/default/Component/azure-templates

param storageAccountName string = take('str${uniqueString(resourceGroup().id)}', 20)
param resourceLocation string = resourceGroup().location
param date string = utcNow('yyyy-MM-dd')

var tags = {
  owner: 'team-devex-and-ai-lab'  // update to your team
  'last-review': date
  environment: 'test'
  'personal-data': 'no'
  repo: 'https://github.com/vippsas/__APP_NAME__'
}

module myStorage 'br:acrvippsakscmn.azurecr.io/vipps/vce/modules/vipps-storage:2022-06-29' = {
  name: toLower(storageAccountName)
  params: {
    location: resourceLocation
    env: 'uat'
    tags: tags
  }
}
