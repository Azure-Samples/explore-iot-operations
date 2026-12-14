metadata name = 'Native HTTP POST connector and action'
metadata description = 'Deploys an optional HTTP/REST connector template, HTTP device and asset with the sample POST management action.'

@description('Name of the existing Azure IoT Operations instance.')
param aioInstanceName string

@description('Name of the existing Azure Device Registry namespace.')
param adrNamespaceName string

@description('Name of the existing custom location for the target cluster.')
param customLocationName string

@description('Azure region of the existing AIO and ADR resources.')
param location string

@description('Sample resource name matching the Kubernetes manifests.')
param sampleName string

@description('Kubernetes namespace containing the sample HTTP echo service.')
param kubernetesNamespace string

@description('Whether to deploy the sample connector template instead of reusing an existing compatible connector.')
param shouldDeployHttpConnector bool

@description('Matching native HTTP/REST runtime and metadata version.')
param httpConnectorVersion string

var topicPrefix = 'samples/${sampleName}'
var endpoint = 'http://${sampleName}.${kubernetesNamespace}.svc.cluster.local:8080'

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

@description('HTTP echo URL reached by the native management action.')
output echoUrl string = '${endpoint}/echo'

@description('Native HTTP asset resource ID.')
output assetId string = httpAsset.id