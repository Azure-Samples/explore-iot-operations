# Azure Edge Desktop — User guide

**Azure Edge Desktop (AED)** is a standalone desktop application that turns a Linux edge device or a Windows x86-64 PC into a ready-to-use Azure Arc and Azure IoT Operations (AIO) environment, or connects directly to an existing Azure Arc-enabled cluster. Everything runs under your own Azure sign-in with explicit approvals, built-in demos, optional observability, an operations console, and an offline **Help** tab.

> [!IMPORTANT]
> AED is for trial use only. It isn't a secure path for production deployments. For production, follow the [Azure IoT Operations production guidelines](https://learn.microsoft.com/azure/iot-operations/deploy-iot-ops/concept-production-guidelines).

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
| **Install** | Connected Windows x64 target | Set up AKS Edge Essentials, Azure Arc and Azure IoT Operations on one page |
| **Azure Arc** | Connected Windows x64 target | The account and the cluster of the Azure Arc connection, **Connect through Arc** and **Disconnect Arc** |
| **Demos** | When AIO is ready | One-click demo catalog (OPC UA, MQTT, ONVIF/media cameras, ACSA, ONNX image recognition, Foundry Local) |
| **Observability** | When AIO is ready | Optional Azure Monitor Managed Prometheus + Azure Managed Grafana deployment and dashboard links |
| **Terminal & Ops** | When connected | In-cluster **Terminal**, **`k9s`**, **MQTT Viewer**, **Camera live view**, **Show an image from a topic**, **Use my own tools**, and **Files** |
| **Admin** | When connected | **Device & K3s**, **Arc + AIO** (including Linux **Broker profile** selector), **Diagnostics**, **Reset to fresh**, and **Remove this environment** |
| **Help** | Always (even offline / before connecting) | Searchable offline **User manual** and **License (EULA)** viewer with SHA-256 verification and **Copy EULA** |

On a Windows PC, **Connect**, **Install** and **Azure Arc** are under **Setup**. While you set the PC up, **Setup** comes first and shows which pages are done. Once AIO runs there, it folds into one row under **Help**, so **Overview**, **Demos** and **Terminal & Ops** come first. Select **Setup** to see the three pages again. It opens by itself when one of them needs you, for example after the Azure Arc connection was lost.

## 3. Three ways to connect

### A. Connect to an existing Arc-enabled cluster

1. Open **Connect**. On the **Existing cluster** card, select **Sign in to Azure first** (device code flow in your browser; private window optional). If your account has several subscriptions, choose one.
2. Choose your **Resource group** and **Arc-enabled cluster**.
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

   If a disk has too little space, setup waits. A line above the button names the disk, its free space and what setup needs.

### C. Set up a new Windows x86-64 PC (AKS Edge Essentials)

1. Open **Connect** › **New cluster · Windows**.
   - **This PC:** Select **Install on this PC**. AED checks the PC without administrator rights and without changing it, then recommends a setup. With **AKS Edge Essentials** selected, select **Continue to Install**.
   - **Another x64 PC:** Select **Connect over SSH** and [turn on SSH there](#turn-on-ssh-on-another-windows-pc).
2. On **Install**, sign in to Azure and check the suggested region, resource group and cluster name. Choose **Preview on** for prev2612 or **Preview off (GA)** for 2612. Check the [release details](./arc-and-aio.md#release-trains).
3. Under **Linux VM memory**, keep **10 GiB**. Choose **16 GiB**, with up to 8 processors, for Foundry Local and camera image recognition, which AED offers on a PC with at least 20 GiB of memory, or **8 GiB, for evaluation only**. You can't change it later. Then accept the **AKS Edge Essentials license terms** and click **Install**. AED checks the [Windows prerequisites](./device-preparation.md#windows-x86-64-pcs-aks-edge-essentials), adds missing tools to your computer, creates the cluster and connects it to Azure Arc. It also makes your Azure account an administrator of the cluster. Where Azure RBAC controls the cluster, you need an Azure role instead.
4. If Hyper-V was off, Install stops once for a restart. On a remote PC, select **Restart the PC and continue** and keep AED open. On this PC, restart it yourself, open AED again and select **Install**.
5. When **Your cluster is ready** appears, select **Install Azure IoT Operations**. AED connects to that cluster through Azure Arc. This sets up terminal access as cluster admin for your account, which stays on the cluster.
6. Review the AIO version, the billable Azure resources and what AED adds to this computer's Azure CLI. Then select **Install AIO**. It uses the `Tiny` broker memory profile. When it's done, select **Open Demos**.

When you connect to the PC again, **Overview** opens and leads to **Demos**, which connects to the same cluster. On **Install**, **Install again or remove** holds the form for a repeat or a removal. Disconnect on **Azure Arc** first.

#### Turn on SSH on another Windows PC

You need the other PC once. SSH stays on after a restart, open to every device on its private network, so use it only on a network that you trust.

1. On that PC, open **Terminal** from Start and run this line. Type **Y** if it asks about terms, and select **Yes** when Windows asks to allow changes.

   ```powershell
   winget install Microsoft.OpenSSH.Preview
   ```

2. Open **Settings** › **Network & internet**, select the connection, then **Private network**. Windows 11 treats a new network as public, where port 22 stays closed.
3. In AED, wait for **Found a Windows PC** and select **Use this PC**. Sign in with a local or Active Directory administrator account: a Microsoft Entra account or a PIN doesn't work over SSH. Approve the host key the first time.

AED looks for the PC by checking port 22 on your network. If you may not search it, select **Stop search** and enter the PC's address. The same panel can open Remote Desktop, copy a message for the person who manages the PC, show a command for a PC without winget or in a company domain, and show how to turn SSH off again.

### D. Try WSL 2 on this PC

For local demos on Windows 11 ARM64 or x64, build 22621 or later. This is not AKS Edge Essentials or a production AIO configuration.

1. Open **Connect** › **New cluster · Windows** › **Install on this PC** and choose **Ubuntu in WSL 2** if it isn't selected. AED recommends it on ARM64, on Windows 11 Home and on a PC with too little memory for AKS Edge Essentials.
2. If WSL is off or too old, select **Turn on WSL** or **Update WSL**, then **Yes** when Windows asks. Windows may need a restart. Open AED again after it.
3. Tick the approval and select **Set up Ubuntu**. AED installs or reopens its own Ubuntu 24.04 distribution. The approval also covers two [limits that all WSL distributions share](./troubleshooting.md#wsl-2-preview), which AED raises only when they are low. There is no Linux password. This step does not enroll Azure Arc.
4. Leave **Keep the cluster running after AED closes** ticked for a demo. The cluster then runs until you sign out of Windows.
5. Check Ubuntu on **Overview**, then return to **Connect** for **Set up everything**. Review the evaluation acknowledgment, Azure sign-in and billable resources.
6. After sleep or restart, select **Set up Ubuntu** again and check readiness before continuing. Disconnecting does not remove Azure resources. See [WSL troubleshooting](./troubleshooting.md#wsl-2-preview).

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

Choose **Resume** where offered. Review the remaining work and approvals. If your target or account has changed, reconnect and review its current state.

On Windows, connect again and select **Install**. AED keeps a finished cluster and adds what is missing. If an earlier setup didn't finish, for example because the PC restarted, it offers **Remove it and install again**, which deletes the unfinished cluster that AED told you about, and its disk. If another unfinished one is there by then, AED removes nothing and offers a new check. A finished cluster stays. If the PC is still working on an earlier setup, wait a few minutes. [Check the Windows trace](./troubleshooting.md#read-a-windows-trace) if the result is uncertain.

If **Install AIO** stopped, select **Check installation readiness**, then **Install AIO**. AED goes on from where it stopped and creates nothing twice.

### Set up a device again after its Azure Arc registration was deleted

**Connect** says **Azure no longer has this device** when someone deleted the Azure Arc registration of a Linux device or its resource group. Azure Arc and AIO on that cluster can't connect again.

1. Select **Set up again**. AED asks Azure once more and checks what there is to delete. This changes nothing.
2. Read what goes for good: K3s and everything on it, the device's saved setup plan and this app's environment in Azure. **Details** lists each item and what stays.
3. Type the device's name and select **Delete and set up again**. AED asks Azure again before each deletion and stops if the registration is back.
4. **Set up everything** opens and asks for its own approval.

AED deletes nothing if it can't prove that it installed K3s, or if the resource group isn't marked as your AED environment. On a PC with Ubuntu 26.10, this took 6 minutes, 5 of them for Azure to delete the resource group. **Set up everything** then took 45 minutes.

## 4. Demos and optional observability

Once AIO is ready:

- Open **Demos** to install or remove individual workloads:
  - **OPC UA simulator & asset flows**
  - **MQTT factory telemetry simulator**
  - **ONVIF / media camera streams** (paired with **Camera live view**)
  - **Azure Container Storage enabled by Azure Arc (ACSA)**
  - **ONNX WebAssembly image recognition** — models are tailored to your deployed MQTT broker memory profile (`Tiny`/`Low`: `SqueezeNet 1.1` / `MobileNet v2 INT8`; `Medium`/`High`: adds `EfficientNet-Lite4 INT8` and `MobileNet v2 FP32`)
  - **Foundry Local** edge inference (where hardware meets requirements)
- On a Windows PC, see [Demos on a Windows PC](#demos-on-a-windows-pc).
- **Remove the camera snapshots demo first:** **Camera snapshots to image recognition** uses Foundry Local, and ACSA if you chose it for the pictures. AED removes neither while that demo is deployed. **Remove selected** starts with the camera snapshots demo. Select the others again once it's gone.
- **Remove works on the whole demo:** If another tool, such as Helm or Flux, holds a part of it, or somebody deployed it again meanwhile, AED stops, [says what it found](./troubleshooting.md#16-remove-of-a-demo-stops-and-names-one-of-its-parts) and how to go on. **Deploy** stops in the same way before it replaces a workload that another tool holds.
- **"Found on the device":** After you open AED again, a running demo can say this instead of **Deployed**. Select **Deploy** to confirm it. Nothing is created twice.
- **One person at a time:** Don't deploy, remove or reset on two computers at once, or while another tool changes the same demo or device. AED checks whose each part is before it deletes, but it can't see a change in the last moment.
- **Camera clips in Azure:** After **Deploy** of the media connector with ACSA, the first files can take 10 minutes. If you removed ACSA and deployed it again within a day, they [can take longer](./troubleshooting.md#17-the-camera-clips-demo-uploads-nothing-to-azure). The demo's last line says until when, if AED can read it.
- Open **Observability** to optionally connect Azure Monitor Managed Prometheus and Azure Managed Grafana (`~1,540 MiB` overhead on the cluster) and jump directly to live dashboards.

### Demos on a Windows PC

The demos also run on the AKS Edge Essentials cluster that **Install** set up, over SSH or on this PC.

1. Open **Demos**. If AED isn't connected to the cluster yet, select **Show the demos**. AED connects through Azure Arc, then checks Azure Arc, AIO and the demos. This can take a few minutes.
2. Select a demo, then **Deploy**. The cards, the steps and **Remove** are the same as on a Linux device.

- **Keep AED open and the computer awake** until the demo is done. Everything goes through Azure Arc with your account, and AED changes nothing in Windows. If the connection ends, the demo stops and says so. Connect again, then select the same action again.
- **Remove takes 2 to 12 minutes,** because AED reads the whole demo again before each change.
- **The memory of the Linux VM counts,** not the memory of the PC. The 10 GiB VM runs every demo except **Image recognition with Foundry Local** and **Camera snapshots to image recognition**, which need the 16 GiB VM.
- **Import discovered assets in the operations experience:** Open [iotoperations.azure.com](https://iotoperations.azure.com), sign in with a work or school account and select the instance on this cluster.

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
- **Reset to fresh** (**Admin** › **Cluster**, Linux devices): Deletes this app's environment in Azure, then K3s with everything on it, so that you can start again. **Scan** and **Dry run** change nothing. **Show plan** lists each step and what stays, and **Reset device** asks for the device's name. **Deep clean** also removes the preparation files that AED created. Azure needs most of the time, about 5 to 10 minutes.
- **Remove this environment** (**Admin** › **Arc + AIO**): Deletes the environment that AED created in Azure: the resource group with everything in it, then what AED made for it outside the group. **Review removal** lists it all first, and you type the resource group's name to confirm. K3s stays on the device.
