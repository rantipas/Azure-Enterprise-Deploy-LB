param location string = 'uaenorth'
param sqlServerName string = 'appsqlserver-${uniqueString(resourceGroup().id)}'
param adminUsername string
@secure()
param adminPassword string

// 1. Deploy Network (VNet + LB)
module net 'modules/network.bicep' = {
  name: 'deploy-network'
  params: { location: location }
}

// 2. Deploy Database (Depends on Network)
module db 'modules/database.bicep' = {
  name: 'deploy-database'
  params: {
    location: location
    sqlServerName: sqlServerName
    sqlAdminUser: adminUsername
    sqlAdminPassword: adminPassword
    subnetId: net.outputs.subnetId
    vnetId: net.outputs.vnetId
  }
}

// 3. Deploy VMs (Depends on Network)
module compute 'modules/compute.bicep' = {
  name: 'deploy-compute'
  params: {
    location: location
    adminUsername: adminUsername
    adminPassword: adminPassword
    subnetId: net.outputs.subnetId
    lbBackendPoolId: net.outputs.lbBackendPoolId // This links VMs to LB
  }
}
