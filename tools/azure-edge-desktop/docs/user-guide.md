# Azure Edge Desktop — User guide

**Azure Edge Desktop (AED)** is a standalone desktop application that turns a Linux edge device or a Windows x86-64 PC into a ready-to-use Azure Arc and Azure IoT Operations (AIO) environment, or connects directly to an existing Azure Arc-enabled cluster. Everything runs under your own Azure sign-in with explicit approvals, built-in demos, optional observability, an operations console, and an offline **Help** tab.

## 1. Install, verify, and launch

1. Download `Azure-Edge-Desktop-Setup-<version>.exe` and `SHA256SUMS.txt` from [GitHub Releases](https://github.com/Azure-Samples/explore-iot-operations/releases) (tag `azure-edge-desktop-v<version>`).
2. Verify the SHA-256 digest before running the installer:

   ```powershell
   Get-FileHash .\Azure-Edge-Desktop-Setup-<version>.exe -Algorithm SHA256
   Get-Content .\SHA256SUMS.txt
   ```

3. Run `Azure-Edge-Desktop-Setup-<version>.exe` interactively:
   - Installs per-user under `%LOCALAPPDATA%\Programs\aio-edge-desktop\` with no administrator privileges required.
   - Detects Windows ARM64 vs x64 automatically (32-bit Windows is refused).
   - Displays the **Azure Edge Desktop Standalone EULA** on both fresh installs and updates (`--updated`). Silent installer invocations (`/S`) exit with code `2` without installing.
4. Launch **Azure Edge Desktop** from the Start menu or desktop shortcut.

## 2. Workspace navigation

Select **Workspaces** > **New workspace** in the header to work on another device without interrupting the first installation. Up to four windows have separate sign-ins, settings, progress and logs. Use a different device and Azure resource group in each. Select an existing workspace to bring it forward. **Cancel** applies only to work in that window and does not undo remote changes.

The left sidebar always shows **Connect** and **Help**, and unlocks target views as you connect:

| Sidebar tab | Availability | Purpose |
| --- | --- | --- |
| **Overview** | When connected | Target summary, cluster/Arc/AIO status, next recommended action, and quick links to Azure Portal, Operations Experience, and Grafana |
| **Connect** | Always | Choose a target or use **Set up everything** for a connected Linux device, including Ubuntu in WSL 2 |
| **Install** | Connected Windows x64 target | Set up AKS Edge Essentials |
| **Azure Arc** | Connected Windows x64 target | Connect through Arc and review the Azure IoT Operations installation |
| **Demos** | When AIO is ready | One-click demo catalog (OPC UA, MQTT, ONVIF/media cameras, ACSA, ONNX image recognition, Foundry Local) |
| **Observability** | When AIO is ready | Optional Azure Monitor Managed Prometheus + Azure Managed Grafana deployment and dashboard links |
| **Terminal & Ops** | When connected | In-cluster **Terminal**, **`k9s`**, **MQTT Viewer**, **Camera live view**, **Show an image from a topic**, **Use my own tools**, and **Files** |
| **Admin** | When connected | **Device & K3s**, **Arc + AIO** (including Linux **Broker profile** selector), **Diagnostics**, **Reset to fresh**, and **Remove this environment** |
| **Help** | Always (even offline / before connecting) | Searchable offline **User manual** and **License (EULA)** viewer with SHA-256 verification and **Copy EULA** |

## 3. Three ways to connect

### A. Connect to an existing Arc-enabled cluster

1. Open **Connect** › **Existing cluster** and click **Sign in to Azure** (device code flow in your browser; private window optional).
2. Choose your **Subscription**, **Resource group**, and **Arc-enabled cluster**.
3. AED checks cluster readiness via Azure Arc Cluster Connect without needing SSH:
   - If AIO is already installed, **Overview**, **Demos**, **Observability**, and **Terminal & Ops** unlock immediately.
   - If AIO is not installed yet on a single-node cluster, click **Install AIO** (deploys AIO with the `Tiny` broker memory profile, prepares Key Vault / Schema Registry / Namespace, and grants your account Operations Experience access).

### B. Set up a new Linux edge device

1. Open **Connect** › **New cluster** › **Linux**.
2. Choose **SSH** (enter host/IP, port, username, and SSH key or password) or **This computer** when running on Linux.
3. Verify the SSH host key fingerprint on first connection (AED stores trusted fingerprints locally under `%APPDATA%\AIO Edge Desktop`).
4. AED checks the Linux device when it connects. Review **Environment status** for preparation, Arc and AIO. If the check needs sudo, select **Check with sudo password**.
   - For an evaluation profile, review and accept the evaluation conditions before setup.
   - On Raspberry Pi 5, review any [boot repair and restart](./device-preparation.md#raspberry-pi-5-boot-repair) included in the preparation approval.
5. Choose how to install:
   - **One-click default (`Tiny` broker):** Click **Set up everything** to run K3s preparation, Azure sign-in, Arc enrollment, Arc access, Operations Experience access, AIO (`Tiny` profile), and the terminal toolbox end to end.
   - **Custom broker memory profile on > 8 GB RAM:** Run **Prepare cluster** first, then open **Admin** › **Arc + AIO**, pick **`Low`** (≥ 10 GB), **`Medium`** (≥ 12 GB), or **`High`** (≥ 16 GB) under **Broker profile**, and click **Enable Arc + AIO** (see [Broker memory profiles and RAM](./arc-and-aio.md#broker-memory-profiles-and-ram)).

### C. Set up a new Windows x86-64 PC (AKS Edge Essentials)

1. Open **Connect** › **New cluster · Windows**. Select **Install on this PC**, then **Continue to Install** with AKS Edge Essentials, or **Connect over SSH** for another x64 PC.
2. On **Install**, sign in to Azure and check the suggested region, resource group and cluster name. Choose **Preview on** for prev2612 or **Preview off (GA)** for 2612. Check the [release details](./arc-and-aio.md#release-trains).
3. Keep the default 10 GiB VM or select **Use an 8 GiB Linux VM for evaluation only**. Then accept the **AKS Edge Essentials license terms** and click **Install**. AED checks [Windows prerequisites and the memory reserve](./device-preparation.md#windows-x86-64-pcs-aks-edge-essentials), installs AKS Edge Essentials and connects the cluster to Azure Arc.
4. In the same workspace and account, select **Connect through Arc**. Check the runtime and billable resources before approving **Install Azure IoT Operations**. This separate step uses the `Tiny` broker memory profile.

### D. Try WSL 2 on this PC

For local demos on Windows 11 ARM64 or x64, use a current [WSL 2 installation](https://learn.microsoft.com/en-us/windows/wsl/install). This is not AKS Edge Essentials or a production AIO configuration.

1. Open **Connect** › **New cluster · Windows** › **Install on this PC**. On ARM64 and Home, WSL 2 Preview is the only local method. If both methods are offered, choose WSL 2 instead of AKS Edge Essentials.
2. Choose a dedicated Linux password on first use. Keep it for later connections. Do not use your Windows password.
3. Review the account and guest changes, tick the approval and select **Connect to Ubuntu**. AED prepares or reopens its own Ubuntu 24.04 distribution. Before login, it checks [shared kernel limits](./troubleshooting.md#wsl-2-preview). The workstation owner may need to raise them manually. This step does not enroll Azure Arc.
4. Check Ubuntu on **Overview**, then return to **Connect** for **Set up everything**. Review the evaluation acknowledgment, Azure sign-in and billable resources. Keep the connection open during your demo.
5. After sleep or restart, reconnect with the same Linux password and check readiness before continuing. Disconnecting does not remove Azure resources. See [WSL troubleshooting](./troubleshooting.md#wsl-2-preview).

### Recover a stopped installation

Keep the original workspace connected. After a failure or cancellation, wait for the previous run to finish stopping. Expand **Recovery terminal** where offered, enter `steps` and press Enter or select **Run check**. Use `help` to see which checks are available.

| Command | What you can check |
| --- | --- |
| `context`, `steps`, `logs` | The target and attempt, reported steps and up to 12 recent activity lines for that run. |
| `host` | Linux preparation state or the presence of an AKS Edge deployment on Windows. The check stages a status script and can require sudo or administrator approval. |
| `account`, `nodes`, `arc`, `pods` | On Linux, check the device's Azure CLI account, node readiness and pressure, or ready Arc and AIO pod counts. Cluster checks require the original verified cluster. |
| `inspect` | Refresh AIO readiness on the current **Connect through Arc** connection. |
| `clear` | Clear the displayed history, not the activity journal. |

Do not enter passwords or shell commands. For interactive work on a connected Linux SSH device, use **Open Terminal & Ops** when available and stop that console before resuming.

Choose **Resume** where offered. Review the remaining work and approvals. On Windows, check the displayed runtime, names and license terms first. A detected deployment is not proof that its node is ready or that a previous process stopped. [Check the PC before retrying](./troubleshooting.md#read-a-windows-trace) if the result is uncertain. If your target or account has changed, reconnect and review its current state.

## 4. Demos and optional observability

Once AIO is ready:

- Open **Demos** to install or remove individual workloads:
  - **OPC UA simulator & asset flows**
  - **MQTT factory telemetry simulator**
  - **ONVIF / media camera streams** (paired with **Camera live view**)
  - **Azure Container Storage enabled by Azure Arc (ACSA)**
  - **ONNX WebAssembly image recognition** — models are tailored to your deployed MQTT broker memory profile (`Tiny`/`Low`: `SqueezeNet 1.1` / `MobileNet v2 INT8`; `Medium`/`High`: adds `EfficientNet-Lite4 INT8` and `MobileNet v2 FP32`)
  - **Foundry Local** edge inference (where hardware meets requirements)
- Open **Observability** to optionally connect Azure Monitor Managed Prometheus and Azure Managed Grafana (`~1,540 MiB` overhead on the cluster) and jump directly to live dashboards.

## 5. Help tab — offline User manual and License (EULA)

Click **Help** in the sidebar at any time (even before connecting to a device or signing in to Azure):

- **User manual:** Offline, searchable reference covering ways to connect, Linux/Windows device preparation, **RAM & MQTT broker memory profiles** (`Tiny` vs > 8 GB `Low`/`Medium`/`High` with exact CLI flags and floors), Azure Arc & AIO setup, demos, observability, Terminal & Ops, and diagnostics. Use the search box to filter sections live.
- **License (EULA):** Displays the full **Azure Edge Desktop Standalone EULA** bundled at `resources\standalone-terms.txt`, along with:
  - Verified **SHA-256** fingerprint computed directly from the bundled file
  - **Copy EULA** button to copy the exact agreement text to your clipboard
  - Expandable **Open-source license (MIT)** notice (`SOURCE-LICENSE.txt`)

## 6. Diagnostics, reset, and cleanup

- **Generate app logs** (**Admin** › **Diagnostics**): Writes a redacted `.log` file you can attach to support requests. Secrets, passwords, private keys, tokens, and connection strings are automatically stripped.
- **Generate AIO support bundle** (**Admin** › **Diagnostics**): Collects cluster-side `az iot ops support create-bundle` diagnostics into a downloadable archive.
- **Reset to fresh** (**Admin**): Removes AIO, Arc, and K3s from a managed Linux device so you can start cleanly (requires explicit confirmation).
- **Remove this environment** (**Admin**): Removes the saved entry from AED without modifying remote Azure or cluster resources unless you explicitly choose teardown.
