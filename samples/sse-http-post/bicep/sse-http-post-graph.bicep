metadata name = 'SSE-triggered HTTP POST dataflow graph'
metadata description = 'Deploys a dedicated profile and graph with native Filter and Map operators to construct the static POST request.'

@description('Name of the existing Azure IoT Operations instance.')
param aioInstanceName string

@description('Name of the existing custom location for the target cluster.')
param customLocationName string

@description('Sample profile and graph name, matching the sample topic prefix.')
param sampleName string

@description('Name of the existing MQTT dataflow endpoint.')
param dataflowEndpointName string

@description('Name of the existing registry endpoint for the built-in graph artifacts.')
param registryEndpointName string

@description('Whether the graph is enabled.')
param isEnabled bool

var topicPrefix = 'samples/${sampleName}'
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

resource customLocation 'Microsoft.ExtendedLocation/customLocations@2021-08-31-preview' existing = {
  name: customLocationName
}

var edgeLocation = {
  name: customLocation.id
  type: 'CustomLocation'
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
}

@description('ARM dataflow graph resource ID.')
output graphId string = graph.id