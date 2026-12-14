metadata name = 'SSE-triggered HTTP POST sample'
metadata description = 'Deploys native SSE and HTTP devices/assets and a dataflow graph for the self-contained Kubernetes clock and MQTT relay.'

targetScope = 'resourceGroup'

@description('Name of the existing Azure IoT Operations instance in this resource group.')
param aioInstanceName string

@description('Name of the existing Azure Device Registry namespace in this resource group.')
param adrNamespaceName string

@description('Name of the existing custom location for the target cluster in this resource group.')
param customLocationName string

@description('Azure region of the existing IoT Operations instance and ADR namespace.')
param location string

@description('Kubernetes namespace where the clock and relay manifests were applied.')
param kubernetesNamespace string = 'azure-iot-operations'

@description('Name of the existing MQTT dataflow endpoint.')
param dataflowEndpointName string = 'default'

@description('Name of the existing registry endpoint used to pull the built-in graph artifacts.')
param registryEndpointName string = 'default'

@description('Deploy the sample HTTP/REST connector template. Set false when reusing an existing compatible Microsoft.Http connector.')
param shouldDeployHttpConnector bool = true

@minLength(1)
@description('Matching native HTTP/REST runtime and metadata version supported by the installed AIO release.')
param httpConnectorVersion string = '1.4.2'

@description('Whether the graph and tick asset are enabled. Disable before cleanup.')
param isEnabled bool = true

var sampleName = 'sse-http-post'
var topicPrefix = 'samples/${sampleName}'
var endpoint = 'http://${sampleName}.${kubernetesNamespace}.svc.cluster.local:8080'

resource adrNamespace 'Microsoft.DeviceRegistry/namespaces@2026-04-01' existing = {
  name: adrNamespaceName
}

resource customLocation 'Microsoft.ExtendedLocation/customLocations@2021-08-31-preview' existing = {
  name: customLocationName
}

var edgeLocation = {
  name: customLocation.id
  type: 'CustomLocation'
}

module httpPost 'http-post-connector.bicep' = {
  params: {
    aioInstanceName: aioInstanceName
    adrNamespaceName: adrNamespaceName
    customLocationName: customLocationName
    location: location
    sampleName: sampleName
    kubernetesNamespace: kubernetesNamespace
    shouldDeployHttpConnector: shouldDeployHttpConnector
    httpConnectorVersion: httpConnectorVersion
  }
}

resource sseDevice 'Microsoft.DeviceRegistry/namespaces/devices@2026-04-01' = {
  parent: adrNamespace
  name: '${sampleName}-clock'
  location: location
  extendedLocation: edgeLocation
  properties: {
    enabled: true
    endpoints: {
      inbound: {
        events: {
          address: '${endpoint}/events'
          endpointType: 'Microsoft.SSEHttp'
          version: '1.0'
          authentication: {
            method: 'Anonymous'
          }
        }
      }
    }
  }
}

resource sseAsset 'Microsoft.DeviceRegistry/namespaces/assets@2026-04-01' = {
  parent: adrNamespace
  name: '${sampleName}-clock'
  location: location
  extendedLocation: edgeLocation
  properties: {
    enabled: isEnabled
    deviceRef: {
      deviceName: sseDevice.name
      endpointName: 'events'
    }
    datasets: [
      {
        name: 'ticks'
        dataSource: 'tick'
        destinations: [
          {
            target: 'Mqtt'
            configuration: {
              topic: '${topicPrefix}/ticks'
              qos: 'Qos1'
              retain: 'Never'
              ttl: 30
            }
          }
        ]
      }
    ]
  }
}

module requestGraph 'sse-http-post-graph.bicep' = {
  params: {
    aioInstanceName: aioInstanceName
    customLocationName: customLocationName
    sampleName: sampleName
    dataflowEndpointName: dataflowEndpointName
    registryEndpointName: registryEndpointName
    isEnabled: isEnabled
  }
  dependsOn: [
    httpPost
    sseAsset
  ]
}

@description('HTTP echo URL reached by the native management action.')
output echoUrl string = httpPost.outputs.echoUrl

@description('Namespaced asset resource IDs for inspection.')
output assetIds array = [httpPost.outputs.assetId, sseAsset.id]

@description('ARM dataflow graph resource ID.')
output graphId string = requestGraph.outputs.graphId