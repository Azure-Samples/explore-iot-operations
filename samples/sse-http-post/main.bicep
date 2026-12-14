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

@description('Kubernetes namespace where resources.yaml was applied.')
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
var fieldIds = [for index in range(0, 210): 'sample-field-${padLeft(string(index), 4, '0')}']
var quotedFieldIds = map(fieldIds, fieldId => '"${fieldId}"')
var filterRules = {
  filter: [
    {
      inputs: ['epoch_ms']
      expression: 'floor($1 / 1000) % 10 != 0'
    }
  ]
}
var mapRules = {
  map: [
    {
      inputs: ['epoch_ms']
      output: 'epoch_ms'
      expression: '$1'
    }
    {
      inputs: ['epoch_ms']
      output: 'field_ids'
      expression: '(${join(quotedFieldIds, ',')})'
    }
  ]
}

resource aioInstance 'Microsoft.IoTOperations/instances@2026-03-01' existing = {
  name: aioInstanceName
}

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

resource httpConnector 'Microsoft.IoTOperations/instances/akriConnectorTemplates@2026-03-01' = if (shouldDeployHttpConnector) {
  parent: aioInstance
  name: '${sampleName}-rest'
  extendedLocation: edgeLocation
  properties: {
    connectorMetadataRef: 'mcr.microsoft.com/azureiotoperations/akri-connectors/rest-metadata:${httpConnectorVersion}'
    deviceInboundEndpointTypes: [
      {
        endpointType: 'Microsoft.Http'
        version: '1.0'
      }
    ]
    diagnostics: {
      logs: {
        level: 'info'
      }
    }
    mqttConnectionConfiguration: {
      host: 'aio-broker:18883'
      protocol: 'Mqtt'
      authentication: {
        method: 'ServiceAccountToken'
        serviceAccountTokenSettings: {
          audience: 'aio-internal'
        }
      }
      tls: {
        mode: 'Enabled'
        trustedCaCertificateConfigMapRef: 'azure-iot-operations-aio-ca-trust-bundle'
      }
    }
    runtimeConfiguration: {
      runtimeConfigurationType: 'ManagedConfiguration'
      managedConfigurationSettings: {
        managedConfigurationType: 'ImageConfiguration'
        imageConfigurationSettings: {
          imageName: 'azureiotoperations/akri-connectors/rest'
          registrySettings: {
            registrySettingsType: 'ContainerRegistry'
            containerRegistrySettings: {
              registry: 'mcr.microsoft.com'
            }
          }
          tagDigestSettings: {
            tagDigestType: 'Tag'
            tag: httpConnectorVersion
          }
          imagePullPolicy: 'IfNotPresent'
          replicas: 1
        }
      }
    }
  }
}

resource httpDevice 'Microsoft.DeviceRegistry/namespaces/devices@2026-04-01' = {
  parent: adrNamespace
  name: '${sampleName}-http'
  location: location
  extendedLocation: edgeLocation
  properties: {
    enabled: true
    endpoints: {
      inbound: {
        http: {
          address: endpoint
          endpointType: 'Microsoft.Http'
          version: '1.0'
          authentication: {
            method: 'Anonymous'
          }
        }
      }
    }
  }
  dependsOn: [
    httpConnector
  ]
}

resource httpAsset 'Microsoft.DeviceRegistry/namespaces/assets@2026-04-01' = {
  parent: adrNamespace
  name: '${sampleName}-http'
  location: location
  extendedLocation: edgeLocation
  properties: {
    enabled: true
    deviceRef: {
      deviceName: httpDevice.name
      endpointName: 'http'
    }
    managementGroups: [
      {
        name: 'requests'
        defaultTimeoutInSeconds: 30
        actions: [
          {
            name: 'post'
            actionType: 'Call'
            targetUri: '${endpoint}/echo'
            topic: '${topicPrefix}/actions/post'
            actionConfiguration: '{"httpMethod":"POST"}'
          }
        ]
      }
    ]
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

resource profile 'Microsoft.IoTOperations/instances/dataflowProfiles@2026-03-01' = {
  parent: aioInstance
  name: sampleName
  extendedLocation: edgeLocation
  properties: {
    instanceCount: 1
  }
}

resource graph 'Microsoft.IoTOperations/instances/dataflowProfiles/dataflowGraphs@2026-03-01' = {
  parent: profile
  name: sampleName
  extendedLocation: edgeLocation
  properties: {
    mode: isEnabled ? 'Enabled' : 'Disabled'
    nodes: [
      {
        name: 'ticks'
        nodeType: 'Source'
        sourceSettings: {
          endpointRef: dataflowEndpointName
          dataSources: ['${topicPrefix}/ticks']
        }
      }
      {
        name: 'cadence'
        nodeType: 'Graph'
        graphSettings: {
          registryEndpointRef: registryEndpointName
          artifact: 'azureiotoperations/graph-dataflow-filter:1.0.0'
          configuration: [
            {
              key: 'rules'
              value: string(filterRules)
            }
          ]
        }
      }
      {
        name: 'payload'
        nodeType: 'Graph'
        graphSettings: {
          registryEndpointRef: registryEndpointName
          artifact: 'azureiotoperations/graph-dataflow-map:1.0.0'
          configuration: [
            {
              key: 'rules'
              value: string(mapRules)
            }
          ]
        }
      }
      {
        name: 'requests'
        nodeType: 'Destination'
        destinationSettings: {
          endpointRef: dataflowEndpointName
          dataDestination: '${topicPrefix}/requests'
        }
      }
    ]
    nodeConnections: [
      { from: { name: 'ticks' }, to: { name: 'cadence' } }
      { from: { name: 'cadence' }, to: { name: 'payload' } }
      { from: { name: 'payload' }, to: { name: 'requests' } }
    ]
  }
  dependsOn: [
    httpAsset
    sseAsset
  ]
}

@description('HTTP echo URL reached by the native management action.')
output echoUrl string = '${endpoint}/echo'

@description('Namespaced asset resource IDs for inspection.')
output assetIds array = [httpAsset.id, sseAsset.id]

@description('ARM dataflow graph resource ID.')
output graphId string = graph.id