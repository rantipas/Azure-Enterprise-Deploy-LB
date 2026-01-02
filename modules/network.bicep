param location string
param vnetName string = 'app-vnet'
param lbName string = 'web-lb'

// 1. Create VNet and Subnets
resource vnet 'Microsoft.Network/virtualNetworks@2023-05-01' = {
  name: vnetName
  location: location
  properties: {
    addressSpace: { addressPrefixes: ['10.0.0.0/16'] }
    subnets: [
      {
        name: 'web-subnet'
        properties: { addressPrefix: '10.0.1.0/24' }
      }
    ]
  }
}

// 2. Create Load Balancer Public IP
resource lbPip 'Microsoft.Network/publicIPAddresses@2023-05-01' = {
  name: '${lbName}-pip'
  location: location
  sku: { name: 'Standard' }
  properties: { publicIPAllocationMethod: 'Static' }
}

// 3. Create Load Balancer (Frontend + Backend Pool + Rules)
resource lb 'Microsoft.Network/loadBalancers@2023-05-01' = {
  name: lbName
  location: location
  sku: { name: 'Standard' }
  properties: {
    frontendIPConfigurations: [{
      name: 'LoadBalancerFrontend'
      properties: { publicIPAddress: { id: lbPip.id } }
    }]
    backendAddressPools: [{ name: 'BackendPool1' }]
    probes: [{
      name: 'HealthProbe'
      properties: { protocol: 'Tcp', port: 80, intervalInSeconds: 15, numberOfProbes: 2 }
    }]
    loadBalancingRules: [{
      name: 'HttpRule'
      properties: {
        frontendIPConfiguration: { id: resourceId('Microsoft.Network/loadBalancers/frontendIPConfigurations', lbName, 'LoadBalancerFrontend') }
        backendAddressPool: { id: resourceId('Microsoft.Network/loadBalancers/backendAddressPools', lbName, 'BackendPool1') }
        probe: { id: resourceId('Microsoft.Network/loadBalancers/probes', lbName, 'HealthProbe') }
        protocol: 'Tcp'
        frontendPort: 80
        backendPort: 80
      }
    }]
  }
}

// OUTPUTS: These are required by other modules
output vnetId string = vnet.id
output subnetId string = vnet.properties.subnets[0].id
output lbBackendPoolId string = lb.properties.backendAddressPools[0].id
