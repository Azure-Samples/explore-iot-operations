# Azure Edge Desktop

**Azure Edge Desktop (AED)** prepares a Linux device or Windows PC for Azure Arc and Azure IoT Operations (AIO), or connects to an existing Arc-enabled cluster. It uses your own Azure sign-in and provides guided setup, demo workloads, observability, and an operations console.

> [!IMPORTANT]
> AED is for trial use only. It isn't a secure path for production deployments. Use it for trials, demos and learning. For production, follow the [Azure IoT Operations production guidelines](https://learn.microsoft.com/azure/iot-operations/deploy-iot-ops/concept-production-guidelines).

> [!NOTE]
> **Binary distribution:** Look for published Windows installers on [GitHub Releases](https://github.com/Azure-Samples/explore-iot-operations/releases) (tag prefix `azure-edge-desktop-v*`). A documentation update does not publish a binary. If the tag or assets are missing, the release is not available here yet.

## Key capabilities

- **Three ways to start (from one Connect screen):**
  - **Existing cluster:** Connect to an Arc-enabled Kubernetes cluster through Azure Arc Cluster Connect, open consoles, or run **Install AIO** on a single-node cluster without AIO.
  - **New cluster · Linux:** Connect over SSH (or locally on a Linux host) to a 64-bit Ubuntu, Debian, or Raspberry Pi OS device; run one-click **Set up everything** (K3s, Azure login, Azure Arc, Arc access, Operations Experience access, AIO, and terminal toolbox) or run each stage individually.
  - **New cluster · Windows:** Select **Install on this PC**. AED checks the PC without changing it and recommends AKS Edge Essentials or [Ubuntu in WSL 2](./docs/user-guide.md#d-try-wsl-2-on-this-pc). **Connect over SSH** sets up AKS Edge Essentials on another x64 PC after [one short line](./docs/user-guide.md#turn-on-ssh-on-another-windows-pc) there. Cluster, Azure Arc and AIO follow on one page.
- **Parallel devices:** Choose **Workspaces** > **New workspace** to prepare a Pi while installing on a Windows PC. Use separate devices and Azure resource groups.
- **Installation recovery:** Use the [Recovery terminal](./docs/user-guide.md#recover-a-stopped-installation) to check a stopped attempt in its original workspace. On Windows, connect again and select **Install**: AED continues a finished cluster and offers to remove an unfinished one. If the outcome is unclear, [read the trace](./docs/troubleshooting.md#read-a-windows-trace).
- **AIO 2612:** Latest offers [GA 1.5.87 or preview 1.6.0-preview.115](./docs/arc-and-aio.md#release-trains) with `azure-iot-ops` 2.12.0. Existing installations keep their own runtime.
- **Demos and optional observability:** On a Linux device or on the [AKS Edge Essentials cluster of a Windows PC](./docs/user-guide.md#demos-on-a-windows-pc), deploy OPC UA simulators, MQTT factory telemetry, ONVIF/media camera streams, Azure Container Storage enabled by Azure Arc (ACSA), ONNX WebAssembly image recognition (adapted to your MQTT broker memory profile), and Foundry Local inference, plus optional Azure Monitor and Azure Managed Grafana dashboards.
- **Terminal & Ops:** Always-available in-cluster **Terminal**, **`k9s`**, **MQTT Viewer** (`mqttui`), **Camera live view**, **Show an image from a topic**, **Use my own tools** (local `kubectl` / MQTT Explorer), and **Files** volume browser.
- **In-app Help tab (User manual + EULA):** Always available in the sidebar with a searchable offline **User manual** (including RAM and MQTT broker memory profile tables) and **License (EULA)** showing the bundled **Azure Edge Desktop Standalone EULA**, its verified SHA-256 fingerprint, a **Copy EULA** button, and an expandable MIT open-source license notice.

## Download and install (Windows)

1. Open the [Azure-Samples/explore-iot-operations Releases](https://github.com/Azure-Samples/explore-iot-operations/releases) page and locate the latest **`Azure Edge Desktop v<version>`** release (tag `azure-edge-desktop-v<version>`).
2. Download both files from the release assets:
   - `Azure-Edge-Desktop-Setup-<version>.exe` — universal per-user Windows installer carrying both **ARM64** and **x64** builds (automatically installs the matching build; 32-bit Windows is refused).
   - `SHA256SUMS.txt` — expected SHA-256 checksum for the installer.
3. Verify the installer SHA-256 before running it:

   ```powershell
   Get-FileHash .\Azure-Edge-Desktop-Setup-<version>.exe -Algorithm SHA256
   Get-Content .\SHA256SUMS.txt
   ```

   Stop if the digest or version differs. Current release installers are unsigned; follow your organization's policy before running them.
4. Run `Azure-Edge-Desktop-Setup-<version>.exe` interactively:
   - **No administrator privileges required** — installs for your user account under `%LOCALAPPDATA%\Programs\aio-edge-desktop\` and creates Start menu and desktop shortcuts named **Azure Edge Desktop**.
   - **Interactive EULA required on every install and update:** Both fresh installations and updates (`--updated`) present the **Azure Edge Desktop Standalone EULA** and require explicit interactive acceptance. Silent installer runs (`/S`) exit with code `2` without installing so the agreement cannot be skipped.
   - After installation, you can read or copy the full bundled agreement and verify its SHA-256 offline at any time under **Help** › **License (EULA)**.
5. **Updating and uninstalling:**
   - To update, run the newer `Azure-Edge-Desktop-Setup-<version>.exe` interactively and review the license terms. Saved trusted hosts, Arc registrations, and activity are preserved under `%APPDATA%\AIO Edge Desktop`.
   - To remove AED, open **Settings > Apps > Installed apps**, select **Azure Edge Desktop**, and choose **Uninstall** (the uninstaller also supports `/S`).

## Supported platforms

| Surface | Supported configurations |
| --- | --- |
| **Workstation (AED installer)** | Windows 10/11 on **ARM64** or **x64** (one universal installer; ARM64 verified natively, x64 verified under Windows on ARM emulation; 32-bit Windows unsupported). |
| **Target — Linux device** | 64-bit Linux (**ARM64** or **AMD64**). **Validated profile:** Ubuntu 24.04 with ≥ 4 CPUs, ≥ 16 GB total RAM, ≥ 10 GB available RAM, and ≥ 10 GB allocatable cluster memory (including NVIDIA Jetson AGX Orin on JetPack 7.2.1). **Evaluation profile (explicit acknowledgment):** Ubuntu 22.04, 24.04, 26.04, 26.10; Debian 12, 13; Raspberry Pi OS 12, 13 (≥ 8 GB cluster memory for `Tiny` broker). ARM32 is refused. |
| **Target — Windows x64** | AKS Edge Essentials with Hyper-V, locally or over SSH. The Linux VM defaults to 10 GiB. Choose 16 GiB, with up to 8 processors, for Foundry Local and camera image recognition, or 8 GiB for evaluation. |
| **Target — WSL 2 Preview** | Local Windows 11 ARM64 or x64, build 22621 or later. AED can turn on or update WSL. Dedicated Ubuntu 24.04 with native K3s. Demos only, not production. Docker is not required. |
| **Target — Existing Arc cluster** | Single-node Arc-enabled K3s cluster reachable through Azure Arc Cluster Connect. |
| **Azure subscription** | Any Azure subscription where your signed-in account holds required resource-group, provider-registration, and role-assignment permissions (see [Azure prerequisites](./docs/azure-prerequisites.md)). |

## RAM and MQTT broker memory profiles (quick summary)

AED defaults to the **`Tiny`** MQTT broker memory profile on **every** device — even when the host has more than 8 GB of RAM — so single-node setups keep headroom for demos and optional observability (`~1,540 MiB`).

- **8 GB RAM (e.g., Raspberry Pi 5 8 GB):** Must use `Tiny` (AED automatically adds `--ops-config operator.webhook.validation.minCapacityMemoryGB=8` and scales broker pods to 1 frontend replica/worker, 1 backend partition/worker, rf 2).
- **Greater than 8 GB RAM (`10 GB`, `12 GB`, `16 GB`, `32 GB+`):** **Set up everything**, Windows **AKS Edge Essentials**, and native Arc **Install AIO** stay on `Tiny`. On a connected Linux device, you can explicitly select **`Low`** (≥ 10 GB), **`Medium`** (≥ 12 GB, unlocks `EfficientNet-Lite4 INT8` and `MobileNet v2 FP32` ONNX models), or **`High`** (≥ 16 GB) under **Admin** › **Arc + AIO** › **Broker profile** **before** deploying AIO.

See [Broker memory profiles and RAM](./docs/arc-and-aio.md#broker-memory-profiles-and-ram) for the complete flag, floor, and RAM-tier matrix.

## Documentation

| Guide | What it covers |
| --- | --- |
| [User guide](./docs/user-guide.md) | End-to-end walkthrough of every view (**Overview**, **Connect**, **Demos**, **Observability**, **Terminal & Ops**, **Admin**, **Help**) |
| [Device preparation](./docs/device-preparation.md) | Linux K3s preparation, supported vs evaluation profiles, Raspberry Pi 5 boot repair, storage floors, and Windows AKS Edge Essentials |
| [Arc and AIO setup](./docs/arc-and-aio.md) | Azure sign-in, Arc enrollment, **Broker memory profiles and RAM (`Tiny` vs > 8 GB)**, release trains, DOE access, and recovery |
| [Terminal & Ops](./docs/terminal-and-ops.md) | In-cluster Terminal, `k9s`, MQTT Viewer, camera live view, topic images, Use my own tools, and Files |
| [Azure prerequisites](./docs/azure-prerequisites.md) | Required Azure resource providers and least-privilege RBAC roles |
| [Security model](./docs/security.md) | Credential isolation, approvals, Standalone EULA enforcement, redaction, and known limits |
| [Troubleshooting](./docs/troubleshooting.md) | Common failure modes (`WebhookInsufficientMemory`, sign-in/MFA, Pi 5 boot, connectors) and diagnostics |
| [Flux Arc-access manifest](./flux/README.md) | Public Kubernetes `ClusterRoleBinding` manifest used by **Set up access through Azure** (`flux/access/cluster-role-binding.yaml`) |
| [Release process](./RELEASE_PROCESS.md) | Maintainer guide for publishing binary GitHub Releases (`azure-edge-desktop-v<version>`) |
| [Changelog](./CHANGELOG.md) | Azure Edge Desktop release history |

## Support and licensing

- **Application binary:** Distribution and use of the compiled Azure Edge Desktop installer and executable are governed by the **Azure Edge Desktop Standalone EULA**, presented during every installation and update and viewable inside the app under **Help** › **License (EULA)**.
- **Documentation and workflows in this folder:** Licensed under the repository's [MIT License](../../LICENSE.md).
- **Issues and feedback:** File bug reports with redacted diagnostics from **Admin** › **Diagnostics** › **Generate app logs** (`.log` file) following the repository's [support guidelines](../../SUPPORT.md) and [security policy](../../SECURITY.md).
