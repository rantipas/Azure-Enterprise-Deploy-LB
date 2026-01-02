param location string
param adminUsername string
@secure()
param adminPassword string
param subnetId string
param lbBackendPoolId string // Passed from network module

var vmNames = ['webvm01', 'webvm02']

resource nics 'Microsoft.Network/networkInterfaces@2023-05-01' = [for vmName in vmNames: {
  name: '${vmName}-nic'
  location: location
  properties: {
    ipConfigurations: [{
      name: 'ipconfig1'
      properties: {
        subnet: { id: subnetId }
        // AUTOMATIC LOAD BALANCER CONNECTION
        loadBalancerBackendAddressPools: [{ id: lbBackendPoolId }]
      }
    }]
  }
}]

resource vms 'Microsoft.Compute/virtualMachines@2023-09-01' = [for (vmName, i) in vmNames: {
  name: vmName
  location: location
  properties: {
    hardwareProfile: { vmSize: 'Standard_B2ms' }
    osProfile: {
      computerName: vmName
      adminUsername: adminUsername
      adminPassword: adminPassword
    }
    storageProfile: {
      imageReference: { publisher: 'MicrosoftWindowsServer', offer: 'WindowsServer', sku: '2019-Datacenter', version: 'latest' }
    }
    networkProfile: { networkInterfaces: [{ id: nics[i].id }] }
  }
}]

// INSTALL IIS & WEB DEPLOY (Based on your screenshot requirements)
resource iisExtension 'Microsoft.Compute/virtualMachines/extensions@2023-09-01' = [for (vmName, i) in vmNames: {
  name: '${vmName}/InstallIIS'
  location: location
  properties: {
    publisher: 'Microsoft.Compute'
    type: 'CustomScriptExtension'
    typeHandlerVersion: '1.10'
    settings: {
      commandToExecute: 'powershell -ExecutionPolicy Unrestricted -Command "Install-WindowsFeature -Name Web-Server, Web-Asp-Net45, Web-ISAPI-Ext, Web-ISAPI-Filter, Web-Mgmt-Service -IncludeManagementTools; [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12; $url = \'https://download.microsoft.com/download/0/1/D/01DC28EA-638C-4A22-A57B-4CEF97755C6C/WebDeploy_amd64_en-US.msi\'; $file = \'C:\\Windows\\Temp\\webdeploy.msi\'; Invoke-WebRequest -Uri $url -OutFile $file; Start-Process msiexec.exe -ArgumentList \'/i\', $file, \'/quiet\', \'/norestart\', \'ADDLOCAL=ALL\' -Wait; Set-Service -Name wmsvc -StartupType Automatic; Start-Service -Name wmsvc"'
    }
  }
  dependsOn: [ vms[i] ]
}]
