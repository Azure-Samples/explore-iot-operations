# Azure Arc and Azure IoT Operations setup

This guide covers Azure sign-in, Azure Arc enrollment, release trains, **MQTT broker memory profiles and RAM sizing (`Tiny` vs > 8 GB RAM)**, Operations Experience access, and safe recovery in **Azure Edge Desktop (AED)**.

## Azure sign-in and credential isolation

- AED uses **Microsoft Entra device code sign-in** (with an optional private browser window button so you can choose a specific tenant or account cleanly).
- Your workstation's existing `~/.azure` CLI profile is **never** copied onto a remote Linux edge device. Linux targets sign in under an isolated session on the target; Windows and existing Arc targets use an isolated local profile managed by AED.
- See [Azure prerequisites](./azure-prerequisites.md) for the required Azure resource providers and least-privilege RBAC roles.

## Release trains

Under **Admin** › **Arc + AIO** (and during guided setup), AED supports three Azure IoT Operations release trains:

| Train | Current release | Notes |
| --- | --- | --- |
| **Latest**, preview off | [2612 GA](https://github.com/Azure/azure-iot-operations/releases/tag/v1.5.87), `1.5.87` | `azure-iot-ops` 2.12.0 |
| **Latest**, preview on (new profile default) | [prev2612](https://github.com/Azure/azure-iot-operations/releases/tag/v1.6.0-preview.115), `1.6.0-preview.115` | `azure-iot-ops` 2.12.0; preview terms and a 3 GiB broker volume |
| **Previous (`n-1`)** | `2610`, `1.5.45` | `azure-iot-ops` 2.11.2 |
| **Two back (`n-2`)** | `2609`, `1.4.112` | `azure-iot-ops` 2.10.0 |

Latest uses the newest qualified CLI and runtime at packaging. AED does not install an arbitrary newer tag from Microsoft Container Registry. A qualified GA build without a public release name is shown by version alone. An older preview is not an alias for the new one. Changing this setting does not switch channels on a running instance.

The default Latest companions are cert-manager 1.3.0 and Secret Store 1.7.1. When enabling Live Data on prev2612, review the effect on **all** MQTT clients: the CLI can raise the namespace-wide session limit to 10 per authentication name. Management actions check the namespace's permission bindings before enabling. An external writer can still add a legacy binding that the CLI removes after the check.

## Retry camera management setup

If AED 1.1.1421 through 1.1.1424 stopped at **Enable camera management actions** immediately after creating the Event Grid namespace, do not delete the namespace or reinstall AIO.

1. Update AED to 1.1.1425 or later. Connect to the same device with the account used for setup.
2. Select **Admin** > **Azure** > **Management actions** > **Read management actions**.
3. Check the instance and role changes. Select **Enable management actions** if offered. This does not replay a camera command.

AED can use Azure's record that this account created the namespace after the AIO instance, or the workspace's own creation proof for up to 24 hours. The 24-hour limit applies to workspace proof, not Azure's record. Both recovery paths check the registry endpoints, role recipients, topic spaces and permission bindings. Live Data does not use these recovery paths. If verification fails, have an Azure administrator check ownership and existing consumers.

## Broker memory profiles and RAM

Azure IoT Operations sets MQTT broker pod count, memory limits, and cluster-admission memory floors from the **broker memory profile** chosen at `az iot ops create` time.

### Default behavior: `Tiny` on every RAM size

**AED defaults to `Tiny` on every device — even when the host has 16 GB, 32 GB, or more RAM.**

Why `Tiny` is the default:
- A single-node edge cluster runs K3s system pods, Azure Arc agents, AIO core services, demo workloads (OPC UA, MQTT, cameras, ONNX, ACSA), and optional observability (`~1,540 MiB` for Managed Prometheus + Grafana collectors).
- `Tiny` reduces baseline consumption. It does not guarantee that every workload fits on a small device. Check actual node capacity and utilization.
- `az iot ops create` rejects clusters with less than `10 GB` allocatable memory unless `--ops-config operator.webhook.validation.minCapacityMemoryGB=8` is passed. AED automatically adds that exact flag whenever **`Tiny`** is selected.

### Exact profile configuration table

| Broker profile | `az iot ops create` flags passed by AED | Broker topology (`frontend` / `backend`) | AED planning floor | AIO 2608+ admission floor | ONNX WebAssembly models unlocked |
| --- | --- | --- | --- | --- | --- |
| **`Tiny`** (default) | `--broker-mem-profile Tiny --broker-frontend-replicas 1 --broker-frontend-workers 1 --broker-backend-part 1 --broker-backend-workers 1 --broker-backend-rf 2 --ops-config operator.webhook.validation.minCapacityMemoryGB=8` | 1 frontend replica × 1 worker; 1 backend partition × 1 worker (rf 2) | **≥ 8 GB** | **8 GB** (via `minCapacityMemoryGB=8`) | `SqueezeNet 1.1`, `MobileNet v2 INT8` |
| **`Low`** | `--broker-mem-profile Low` | AIO `Low` profile defaults | **≥ 10 GB** | **10 GB** | `SqueezeNet 1.1`, `MobileNet v2 INT8` |
| **`Medium`** | `--broker-mem-profile Medium` | AIO `Medium` profile defaults | **≥ 12 GB** | **10 GB** | Adds `EfficientNet-Lite4 INT8`, `MobileNet v2 FP32` |
| **`High`** | `--broker-mem-profile High` | AIO `High` profile defaults | **≥ 16 GB** | **10 GB** | Adds `EfficientNet-Lite4 INT8`, `MobileNet v2 FP32` |

> [!IMPORTANT]
> **AED planning floors vs AIO admission floors:** On AIO 2608+, the platform's own admission webhook enforces `8 GB` for `Tiny` (with `minCapacityMemoryGB=8`) and `10 GB` for `Low`, `Medium`, and `High`. AED intentionally enforces higher planning floors (`12 GB` for `Medium`, `16 GB` for `High`) so single-node hosts keep headroom for demo apps and optional observability. If a node's reported allocatable memory is below the selected profile's floor, AED warns or blocks before `az iot ops create` fails with `WebhookInsufficientMemory`.

### What happens when RAM is greater than 8 GB?

Which profile is used depends on **which setup path you run**:

| Setup path | Broker profile used on > 8 GB RAM | Can you pick `Low` / `Medium` / `High`? |
| --- | --- | --- |
| **Linux — Set up everything** (one-click) | Always **`Tiny`** | No — run **Prepare cluster** first, then choose a profile in **Admin** › **Arc + AIO** before **Enable Arc + AIO** |
| **Linux — Admin › Arc + AIO › Enable Arc + AIO** | Defaults to **`Tiny`**; uses your selected **`Tiny`**, **`Low`**, **`Medium`**, or **`High`** | **Yes** — select **Broker profile** before clicking **Enable Arc + AIO** |
| **Windows — AKS Edge Essentials** (10 GiB default, 16 GiB, or 8 GiB evaluation) | Always **`Tiny`** | No. The 8 GiB VM requires a separate capacity review and acknowledgment. |
| **WSL 2 Preview** | Linux **Set up everything** uses **`Tiny`** | Follow the Linux workflow. Check the resources available to Ubuntu before changing the profile. |
| **Existing Arc cluster — Install AIO** | Always **`Tiny`** | No — fixed to `Tiny` for safe single-node installation |

### Recommended profile by total device RAM (Linux)

| Total host RAM | Recommended profile | Practical guidance |
| --- | --- | --- |
| **8 GB** (e.g., Raspberry Pi 5 8 GB) | **`Tiny`** (required) | Only valid profile; leave heavy optional stacks off if running multiple camera + ONNX demos simultaneously. |
| **10–12 GB** | **`Tiny`** (default) or **`Low`** (≥ 10 GB) / **`Medium`** (≥ 12 GB) | Keep `Tiny` if enabling optional observability (`~1,540 MiB`) plus multiple demos; pick `Low` for higher MQTT throughput, or `Medium` (at ≥ 12 GB) if you specifically want larger ONNX models without full observability. |
| **16 GB** (validated profile) | **`Tiny`** (default) or **`Medium`** / **`High`** | `Tiny` gives maximum demo + observability headroom; `Medium` unlocks `EfficientNet-Lite4 INT8` and `MobileNet v2 FP32` comfortably; `High` is supported when MQTT broker throughput is the priority. |
| **32 GB+** (e.g., Jetson AGX Orin 64 GB, edge server) | **`Medium`** or **`High`** (or **`Tiny`** for lightweight demos) | Plenty of memory for **`High`** broker + full demo catalog + Managed Prometheus & Grafana + GPU/ONNX workloads. |

### Immutability after creation

Azure IoT Operations **does not allow changing the MQTT broker memory profile in place** after `az iot ops create` succeeds. To switch profiles later (for example from `Tiny` to `Medium`), re-create the AIO instance (or use **Admin** › **Reset to fresh** on a Linux device) and select the desired profile before deploying AIO again.

## What Enable Arc + AIO configures

1. **Azure resource providers:** Verifies or registers required namespaces (see [Azure prerequisites](./azure-prerequisites.md)).
2. **Azure Arc enrollment:** Connects the cluster (`az connectedk8s connect`) and enables custom locations (`--enable-custom-locations`).
3. **Azure Arc access & Cluster Connect:** Grants your signed-in identity cluster RBAC so both Azure Portal and AED **Terminal & Ops** work cleanly.
4. **Backing Azure resources:** Creates or reuses the Azure Key Vault, Schema Registry, Azure Device Registry Namespace, and optional Arc Site in your selected resource group.
5. **Key Vault Secrets Officer & Operations Experience (DOE) access:** Assigns the exact roles your account needs to manage secrets and open the Operations Experience portal.
6. **AIO initialization & creation:** Runs `az iot ops init` and `az iot ops create` with the selected release train and broker memory profile.
7. **Terminal toolbox (Linux):** Deploys the in-cluster operations toolbox so **Terminal & Ops** (`Terminal`, `k9s`, `MQTT Viewer`, `Files`) opens immediately.

## Safe reruns and recovery

Every setup step is designed to be **idempotent**:
- If a transient Azure ARM throttling or network error interrupts a stage, rerun the same action — AED inspects existing Arc, Key Vault, Schema Registry, Namespace, and AIO resources and resumes without duplicating them.
- If **Install AIO** through Azure Arc stopped, select **Check installation readiness**, then **Install AIO**. AED recognizes its own unfinished installation of the same AIO release and goes on from there. It does not repair or replace an installation that something else created.
- If a previous run left a half-created AIO deployment on a Linux device, use **Admin** › **Reset to fresh** to return the device cleanly to a baseline state before re-deploying.

## Arc access through Azure (Flux configuration)

When connecting to an existing Arc-enabled cluster that does not use Azure RBAC (`aadProfile.enableAzureRBAC: false`) and returns HTTP `403` for your account without SSH access, AED offers **Set up access through Azure** (with explicit confirmation showing the cluster, account, role, repository, branch, and pinned commit SHA).

- AED installs or reuses the cluster's `microsoft.flux` extension (`flux-system`) and creates a per-account Flux configuration `aed-arc-access-<object ID>` via ARM (`Microsoft.KubernetesConfiguration/fluxConfigurations`, API `2023-05-01`).
- The configuration reconciles [`../flux/access/cluster-role-binding.yaml`](../flux/access/cluster-role-binding.yaml) from an immutable pinned commit SHA on `main` with `postBuild.substitute` for `AED_OBJECT_ID` and `AED_USER_PRINCIPAL_NAME` (`prune: true`).
- To revoke the binding at any time, choose **Remove access through Azure** in AED or delete `aed-arc-access-<object ID>` in the Azure portal (see [Flux Arc-access manifest](../flux/README.md)).
