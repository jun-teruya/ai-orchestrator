```bicep
targetScope = 'subscription'

@description('Environment: dev | stg | prod')
param environment string

@description('Azure region')
param location string = 'japaneast'

@description('Resource name prefix')
param prefix string = 'aiorch'

var resourceGroupName = '${prefix}-${environment}-rg'
var resourceGroupNameDr = '${prefix}-${environment}-dr-rg'

resource rg 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupName
  location: location
}

resource rgDr 'Microsoft.Resources/resourceGroups@2024-03-01' = {
  name: resourceGroupNameDr
  location: 'japanwest'
}

module network 'modules/network.bicep' = {
  scope: rg
  name: 'network'
  params: {
    prefix: prefix
    environment: environment
    location: location
  }
}

module keyVault 'modules/key-vault.bicep' = {
  scope: rg
  name: 'kv'
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: network.outputs.privateEndpointSubnetId
  }
}

module serviceBus 'modules/service-bus.bicep' = {
  scope: rg
  name: 'sb'
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: network.outputs.privateEndpointSubnetId
  }
}

module cosmos 'modules/cosmos.bicep' = {
  scope: rg
  name: 'cosmos'
  params: {
    prefix: prefix
    environment: environment
    location: location
    secondaryLocation: 'japanwest'
    subnetId: network.outputs.privateEndpointSubnetId
  }
}

module containerApps 'modules/container-apps.bicep' = {
  scope: rg
  name: 'ca'
  params: {
    prefix: prefix
    environment: environment
    location: location
    subnetId: network.outputs.containerAppsSubnetId
    keyVaultName: keyVault.outputs.name
    serviceBusNamespace: serviceBus.outputs.namespaceName
    cosmosAccountName: cosmos.outputs.accountName
  }
}

module apim 'modules/apim.bicep' = {
  scope: rg
  name: 'apim'
  params: {
    prefix: prefix
    environment: environment
    location: location
    backendUrl: containerApps.outputs.ingestionFqdn
    subnetId: network.outputs.apimSubnetId
  }
}

module monitoring 'modules/monitoring.bicep' = {
  scope: rg
  name: 'monitoring'
  params: {
    prefix: prefix
    environment: environment
    location: location
  }
}

output apimGatewayUrl string = apim.outputs.gatewayUrl
output containerAppFqdn string = containerApps.outputs.ingestionFqdn
output keyVaultUri string = keyVault.outputs.uri
```
