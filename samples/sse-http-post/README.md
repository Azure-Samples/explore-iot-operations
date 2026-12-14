# SSE-triggered HTTP POST management actions

Use a one-second SSE clock to trigger a native HTTP POST every ten seconds with
210 synthetic field identifiers. The native connector calls an in-cluster echo
endpoint. No customer data, external echo API, custom image build, or cloud
management-action routing is required.

The body fields are static Map configuration. No Key Vault body Secret, ADR body
property, runtime body reader, or dynamic body synchronization is needed. Changing
the selected fields is a graph-configuration update. Authentication/TLS secrets for
real protected endpoints are a separate concern; the sample uses a local anonymous echo.

```mermaid
flowchart LR
    clock[ConfigMap clock /events] -->|tick| sse[Native SSE connector]
    sse -->|MQTT ticks| graph[Built-in Filter and Map]
    graph -->|JSON request| relay[ConfigMap MQTT relay]
    relay -->|Native MQTT 5 properties| http[Native HTTP connector]
    http -->|POST /echo| echo[ConfigMap echo endpoint]
    http -->|Correlated reply| observer[Verifier in relay pod]
```

## Files and deployment boundary

* [time-sse.yaml](time-sse.yaml) groups the clock/echo ConfigMap, Service, and
  Deployment. Its embedded `clock.py` serves `/events`, `/echo`, and `/healthz`.
* [http-post-relay.yaml](http-post-relay.yaml) groups the relay ConfigMap,
  ServiceAccount, and Deployment. Its embedded `relay.py` also includes the verifier.
  Each Deployment mounts the ConfigMap in the same component file at `/app`.
  There is no separate Python source upload or local graph-rendering command.
* [bicep/http-post-connector.bicep](bicep/http-post-connector.bicep) groups optional HTTP/REST
  connector activation, the native HTTP device and asset, and its POST management
  action, target URL, and invocation topic.
* [bicep/sse-http-post-graph.bicep](bicep/sse-http-post-graph.bicep) groups the dedicated profile
  and graph, including the cadence Filter and static-body Map.
* [bicep/main.bicep](bicep/main.bicep) is the deployment entry point. It creates the native SSE
  device/asset and invokes the two Bicep components in dependency order. It does not
  apply Kubernetes YAML, install SSE, or upgrade an existing shared connector.

The relay only forwards MQTT and adds native invocation properties. The **native
HTTP connector performs the POST**. Kubernetes and ARM are separate deployment
steps; this avoids deployment scripts and experimental Kubernetes Bicep extensions.
The graph and HTTP connector components are ARM-managed Bicep, not Kubernetes YAML.
Use the component links to inspect or document them; deploy through the main template
so their parameters, custom location and ordering remain consistent.

## Prerequisites

* A disposable AIO instance with the native `Microsoft.SSEHttp` connector template
  installed and healthy. The sample can install the HTTP/REST template through
  Bicep, or reuse an existing compatible template. The HTTP connector must support POST
  management actions: metadata `1.4.2` and `1.5.0-preview.3` expose this contract;
  `1.2.0` does not. Select a runtime/metadata pair supported by your AIO release.
* The existing AIO instance, Device Registry namespace and custom location must
  be in the same Azure resource group for this template.
* MQTT `default` dataflow endpoint and MCR `default` registry endpoint, with access
  to `graph-dataflow-filter:1.0.0` and `graph-dataflow-map:1.0.0`.
* The TLS/SAT broker at `aio-broker:18883`, token audience `aio-internal`, and
  `azure-iot-operations-aio-ca-trust-bundle` ConfigMap in the AIO namespace.
* Broker permission for ServiceAccount `sse-http-post`: connect, subscribe to
  `samples/sse-http-post/requests`, `samples/sse-http-post/actions/post`, and
  `samples/sse-http-post/responses`; publish to `samples/sse-http-post/actions/post`.
  Have an administrator grant those rights if necessary. This sample does not
  replace broker policies or expose an anonymous broker listener.
* Azure CLI with Bicep and `azure-iot-ops`, `kubectl`, and Bash. You need permission
  to deploy the sample ARM and Kubernetes resources.
* Image access to `python:3.12-alpine` and
  `ghcr.io/astral-sh/uv:python3.12-alpine`, and PyPI access inside the relay for
  `paho-mqtt==2.1.0`. Installing the dependency at startup is a development convenience;
  restricted/production environments should use an approved prebuilt image.

The template uses Device Registry API `2026-04-01` and the fork's existing AIO
API family `2026-03-01`. A newer published API is not evidence that an older
installed cluster supports its runtime features. No AIO upgrade is performed.

## 1. Set and verify the target

From this sample directory, fill in the values for your development installation.
Keep the same Bash shell open through cleanup:

```bash
set -euo pipefail
export AIO_SUBSCRIPTION='<subscription-id>'
export AIO_RESOURCE_GROUP='<resource-group>'
export AIO_INSTANCE='<existing-aio-instance>'
export ADR_NAMESPACE='<existing-device-registry-namespace>'
export CUSTOM_LOCATION='<existing-custom-location>'
export AIO_LOCATION='<region-of-the-existing-aio-and-adr-resources>'
export KUBE_CONTEXT='<context-of-the-same-physical-cluster>'
export AIO_NAMESPACE='azure-iot-operations'
export DEPLOY_HTTP_CONNECTOR=true
export HTTP_CONNECTOR_VERSION='1.4.2'
AZURE=(--subscription "${AIO_SUBSCRIPTION}" --instance "${AIO_INSTANCE}"
  --resource-group "${AIO_RESOURCE_GROUP}")
PARAMETERS=(aioInstanceName="${AIO_INSTANCE}" adrNamespaceName="${ADR_NAMESPACE}"
  customLocationName="${CUSTOM_LOCATION}" location="${AIO_LOCATION}"
  kubernetesNamespace="${AIO_NAMESPACE}"
  shouldDeployHttpConnector="${DEPLOY_HTTP_CONNECTOR}"
  httpConnectorVersion="${HTTP_CONNECTOR_VERSION}")
az account show --query '{subscription:id,tenant:tenantId}' -o json
az iot ops show "${AZURE[@]}" --query '{id:id,location:location,customLocation:extendedLocation.name}' -o json
kubectl --context "${KUBE_CONTEXT}" get nodes
```

Confirm the Azure custom location and Kubernetes context identify the same cluster.
Every command below selects the target explicitly and does not change your login
or active Kubernetes context. Stop if any `sse-http-post` sample name is already
used by resources you did not create. This sample is not intended for customer clusters.

List the installed connector templates before choosing whether to create one:

```bash
az iot ops connector template list "${AZURE[@]}" -o table
```

When a compatible `Microsoft.Http` version `1.0` connector already exists, set
`DEPLOY_HTTP_CONNECTOR=false` before building the `PARAMETERS` array above. Do not
create a second template for the same endpoint type/version or silently upgrade
an existing one. The default `true` creates `sse-http-post-rest` with one replica,
matching runtime/metadata tags and TLS/SAT broker authentication. Select a version
supported by your installed AIO release; `1.4.2` is the metadata-verified default,
not an automatic compatibility check. Keep these parameter values unchanged across
staging, activation and disable deployments. Setting the switch false later does
not remove a template previously created by an incremental ARM deployment.

## 2. Validate locally and review Azure changes

```bash
mkdir -p .generated
az bicep build --file bicep/main.bicep --outfile .generated/main.json
az deployment group what-if \
  --subscription "${AIO_SUBSCRIPTION}" --resource-group "${AIO_RESOURCE_GROUP}" \
  --template-file bicep/main.bicep --parameters "${PARAMETERS[@]}" isEnabled=false
```

The local build does not deploy. What-if reads Azure and requires authentication.
Expect two devices, two assets, one dedicated profile, one graph and, when requested,
the new `sse-http-post-rest` connector template. Existing AIO, connector templates,
broker policies and unrelated dataflows must not change.
The two Bicep components also appear as nested ARM deployments; those deployment
records are not extra workloads or connector instances.

## 3. Apply the Kubernetes resources

```bash
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" apply -f time-sse.yaml
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" apply -f http-post-relay.yaml
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" \
  rollout status deployment/sse-http-post --timeout=180s
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" \
  rollout status deployment/sse-http-post-relay --timeout=300s
```

These commands create the component ConfigMaps with embedded code, ServiceAccount,
HTTP/SSE Service and Deployment, and relay Deployment. No `kubectl create configmap --from-file`
step, local Python installation, or custom container image is needed.
Readiness of the relay proves its MQTT subscriptions, not an HTTP round trip.

## 4. Deploy the native resources with Bicep

First stage with the SSE asset and graph disabled:

```bash
az deployment group create --name sse-http-post \
  --subscription "${AIO_SUBSCRIPTION}" --resource-group "${AIO_RESOURCE_GROUP}" \
  --template-file bicep/main.bicep --parameters "${PARAMETERS[@]}" isEnabled=false
```

Inspect the resources defined in
[bicep/http-post-connector.bicep](bicep/http-post-connector.bicep) in the operations experience.
The HTTP device/asset is
`sse-http-post-http`, endpoint `http`, group `requests`, action `post`. The action
is `Call` with `{"httpMethod":"POST"}` and target
`http://sse-http-post.<namespace>.svc.cluster.local:8080/echo`.
There is no polling HTTP dataset.

When `DEPLOY_HTTP_CONNECTOR=true`, Bicep also creates the native connector template
`sse-http-post-rest`; this is the HTTP/REST activation step, not just asset creation.
The Akri operator manages its connector pods. Check the template and its allocated
workload health before enabling the graph. The device declaration depends on template
creation, but ARM completion alone does not establish runtime readiness.

```bash
az iot ops connector template list "${AZURE[@]}" -o table
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" get connectortemplate
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" get pods
```

The SSE device/asset is `sse-http-post-clock`, endpoint `/events`. Its dataset's
data source is the SSE event type **`tick`**, not a URL path. The profile and graph
are both `sse-http-post`. All native resources have the correct custom location.

Enable the tick asset and graph when the native connectors are ready:

```bash
az deployment group create --name sse-http-post \
  --subscription "${AIO_SUBSCRIPTION}" --resource-group "${AIO_RESOURCE_GROUP}" \
  --template-file bicep/main.bicep --parameters "${PARAMETERS[@]}" isEnabled=true
```

The graph in [bicep/sse-http-post-graph.bicep](bicep/sse-http-post-graph.bicep) drops messages
when the Filter expression `floor($1 / 1000) % 10 != 0` is true, so
only ten-second boundaries pass despite subsecond jitter. The native Map preserves
`epoch_ms` and builds the 210-element `field_ids` array. Python does not render this graph.
Edit the static body in this graph component, not in the relay or a body Secret.

| Purpose | Topic |
|---------|-------|
| SSE ticks | `samples/sse-http-post/ticks` |
| Graph output / relay input | `samples/sse-http-post/requests` |
| Native POST invocation | `samples/sse-http-post/actions/post` |
| Correlated action reply | `samples/sse-http-post/responses` |

The relay's topics are environment variables in the manifest. Keep them aligned
with Bicep if you customize the sample. It forwards arbitrary payload bytes; it
does not generate field selections or implement an HTTP client.

## 5. Verify the end-to-end response

Run the verifier already embedded in the relay ConfigMap:

```bash
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" \
  exec deployment/sse-http-post-relay -- \
  uv run --offline --no-project --with paho-mqtt==2.1.0 \
  python /app/relay.py --verify --count 3 --timeout 300
```

It passively observes native MQTT properties and requires three distinct correlated
successful replies. It checks all field IDs, event-time boundary, echoed POST body,
Content Type, and byte hash. Expect `PASS replies=1/3`, `2/3`, `3/3` and exit zero.
It does not publish test requests; missing responses fail after 300 seconds.
Provisioning success and local unit tests do not count as an E2E pass.

Cold WASM artifact pulls can take several minutes. Inspect diagnostics before retrying:

```bash
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" \
  logs deployment/sse-http-post-relay --tail=30
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" \
  logs deployment/sse-http-post --tail=30
```

## 6. Clean up only the sample

Disable new tick production and graph processing first. Allow accepted invocations
to finish or time out, and verify the target before deleting resources:

```bash
az deployment group create --name sse-http-post \
  --subscription "${AIO_SUBSCRIPTION}" --resource-group "${AIO_RESOURCE_GROUP}" \
  --template-file bicep/main.bicep --parameters "${PARAMETERS[@]}" isEnabled=false
```

Once no invocation is in flight, remove the graph before its profile, and assets
before their devices. Do not delete the resource group, AIO instance or ADR namespace:

```bash
az iot ops dataflowgraph delete "${AZURE[@]}" --profile sse-http-post --name sse-http-post --yes
az iot ops dataflow profile delete "${AZURE[@]}" --name sse-http-post --yes
for resource_name in sse-http-post-clock sse-http-post-http; do
  az iot ops ns asset delete "${AZURE[@]}" --name "${resource_name}" --yes
  az iot ops ns device delete "${AZURE[@]}" --name "${resource_name}" --yes
done
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" delete -f http-post-relay.yaml
kubectl --context "${KUBE_CONTEXT}" -n "${AIO_NAMESPACE}" delete -f time-sse.yaml
```

If this deployment created `sse-http-post-rest`, remove it only after the sample
devices are gone and you have confirmed no other device relies on it:

```bash
if [[ "${DEPLOY_HTTP_CONNECTOR}" == true ]]; then
  az iot ops connector template delete "${AZURE[@]}" --name sse-http-post-rest
fi
```

Never delete a pre-existing shared HTTP/REST or SSE connector template.

Deleting the ARM deployment history alone does not delete its resources. If a
previous deployment failed partway through, inspect the target and skip only
resources confirmed absent; stop on permission/network errors rather than ignoring them.

## Limitations and troubleshooting

* Native MQTT 5 Response Topic, Correlation Data, expiry and Content Type are
  required. JSON fields and MQTT User Properties with similar names do not replace
  them. Tested Map versions `1.0.0` and `1.1.0` did not set native Response Topic,
  which is why the MQTT-only relay remains explicit.
* The generic relay rejects retained messages, drops messages while busy, allows
  one outstanding invocation, and pauses after a reply timeout. It has no durable
  queue, tick deduplication, or exactly-once guarantee. Check the target before restarting.
* An expired MQTT message or missing reply does not prove that an HTTP operation
  was never executed. QoS 1 and pod restarts can produce duplicates.
* Authentication uses a refreshed projected SAT and verified broker TLS. The local
  echo service intentionally uses anonymous HTTP; it is not a production API example.
* The verifier expects success metadata `__stat=200`; verify that contract for your
  connector release. HTTP/application errors are not accepted as normal output.
* Missing MQTT subscriptions: check ServiceAccount permissions and token audience.
* No ticks: confirm the SSE event type is `tick` and the asset is enabled.
* No POST: verify that the HTTP template exposes management actions and the graph is enabled.
* Editing the ConfigMap does not restart processes. After changing embedded code,
  explicitly restart only these sample Deployments during an approved test window.

## Optional local tests

The tests load the actual Python blocks from [time-sse.yaml](time-sse.yaml) and
[http-post-relay.yaml](http-post-relay.yaml),
not copies in standalone runtime files. A local Python environment is only needed
for these checks, not for deployment:

```bash
uv sync
uv run pytest -q
```

See [HTTP connector configuration](https://learn.microsoft.com/azure/iot-operations/discover-manage-assets/howto-use-http-connector),
[SSE connector configuration](https://learn.microsoft.com/azure/iot-operations/discover-manage-assets/howto-use-sse-connector),
and [local MQTT versus cloud management actions](https://learn.microsoft.com/azure/iot-operations/discover-manage-assets/howto-use-management-actions).
