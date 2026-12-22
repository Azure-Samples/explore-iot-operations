# Troubleshooting

This guide covers the most common issues encountered when preparing edge devices or deploying Azure Arc and Azure IoT Operations (AIO) with **Azure Edge Desktop (AED)**.

## 1. `WebhookInsufficientMemory` or broker profile refused

**Symptom:** `az iot ops create` fails with `WebhookInsufficientMemory`, or AED warns that node allocatable memory is below the selected broker profile's floor.

**Cause and fix:**
- AIO 2608+ rejects clusters below `10 GB` allocatable memory unless `--broker-mem-profile Tiny` is paired with `--ops-config operator.webhook.validation.minCapacityMemoryGB=8` (which AED automatically passes for `Tiny`).
- On an **8 GB** device (such as Raspberry Pi 5 8 GB), **`Tiny`** is the only supported profile.
- On devices with **10–15 GB** RAM, ensure your chosen profile matches AED's planning floor (`Tiny` ≥ 8 GB, `Low` ≥ 10 GB, `Medium` ≥ 12 GB, `High` ≥ 16 GB).
- Note that the broker memory profile cannot be changed in place after AIO is created; on Linux, use **Admin** › **Reset to fresh** to start cleanly with a different profile. See [Broker memory profiles and RAM](./arc-and-aio.md#broker-memory-profiles-and-ram).

## 2. Raspberry Pi 5 K3s or AIO pods fail to start

**Symptom:** Preparation reports missing memory cgroups or `16384`-byte kernel pages on a Raspberry Pi 5.

**Fix:**
- Review the [boot repair](./device-preparation.md#raspberry-pi-5-boot-repair) in the preparation approval. If the repair could not start, select **Fix & restart** when offered.
- Let AED reconnect and verify the restart. If the wait times out, select **Resume recovery** on the recovery card.

## 3. Storage headroom refusal

**Symptom:** AED refuses to start **Prepare cluster**, **Enable Arc + AIO**, or a demo installation because disk space or inodes are below threshold.

**Fix:**
- Free space on `/` (and `/var/lib/rancher` if separate) until the host has at least **10 GiB free**, **20% free capacity**, and **10% free inodes**.
- After freeing space, reconnect and review **Environment status**. Retry only the operation that stopped.

## 4. Azure sign-in, MFA, or Conditional Access errors (`AADSTS50076`, `AADSTS53000`)

**Symptom:** Device code sign-in completes in the browser, but token acquisition fails with `AADSTS50076` (MFA required) or `AADSTS53000` (device compliance required).

**Fix:**
- Use the **Open in private browser window** option during sign-in so you authenticate directly against the target tenant without stale session cookies.
- If your tenant enforces Conditional Access requiring a compliant workstation for Azure CLI device code sign-in, sign in from a compliant browser profile on your workstation or contact your tenant administrator.

## 5. Existing Arc cluster cannot open Terminal & Ops

**Symptom:** Connecting to an existing Arc-enabled cluster succeeds in Azure ARM, but **Terminal**, **`k9s`**, or **MQTT Viewer** fails to attach.

**Fix:**
- Confirm **Azure Arc Cluster Connect** (`az connectedk8s enable-features --features cluster-connect`) is enabled on the cluster.
- Verify your signed-in account has **Azure Arc Kubernetes Cluster Admin** (or appropriate RBAC) on the Arc cluster resource.
- Confirm the Arc `clusterconnect-agent` and `resource-sync-agent` pods are `Running` in the `azure-arc` namespace.

## 6. ONVIF / media camera connector fails on AIO 2610+

**Symptom:** Media or ONVIF camera demo fails template validation on AIO 2610+.

**Fix:**
- Check the media or ONVIF connector under **Admin** > **Arc + AIO** > **Component versions**. Use 1.6.5 or newer. Changing the AIO release train does not upgrade an existing template.

## 7. Remote Windows SSH install appears stalled during AKS Edge Essentials deployment

**Symptom:** An earlier build stopped between SSH stages, or deployment timed out after 45 minutes despite progress messages. Retrying found a disk but could not export a kubeconfig.

**Fix:**
- Use **AED 1.1.1421 or later**. AED reuses the verified script on the PC. The Windows deployment stage now allows up to 120 minutes. Readiness checks wait up to 15 minutes for the node, K3s service, fresh private kubeconfig and Kubernetes API.
- A timeout or lost connection does not mean the deployment stopped. Check `Get-AksEdgeDeploymentInfo` and `Get-AksEdgeLogs` on the PC, wait for existing work to finish, then reconnect and choose **Install again**. Do not delete the VM or start a second creation because a disk exists.
- Open **Show details** on the **Install** tab to inspect live step output (`Host script verified; starting stage ...` and K3s API polling attempts), and verify the SSH account is a member of the remote Windows PC's **Administrators** group.

### WSL 2 Preview

Open **Admin** › **Diagnostics** › **Generate app logs**. Look for `WSL 2 stage=` and elapsed time. Check the Windows build, `wsl --version`, `wsl --list --verbose`, network access to Ubuntu packages and the Linux account password. A successful connection is not proof that K3s or Azure Arc is ready.

At `limits`, AED checks shared kernel values before account setup or login. In PowerShell run `wsl -d AzureEdgeDesktop -u root --exec sysctl fs.inotify.max_user_instances fs.inotify.max_user_watches fs.file-max`. The minima are 8192 instances, 524288 watches and 100000 open files. A fresh WSL VM can have only 128 instances. With workstation owner approval, raise only the low limits using the command AED shows. For example, for low instances alone, run `wsl -d AzureEdgeDesktop -u root --exec sysctl -w fs.inotify.max_user_instances=8192`. For low watches alone, use `fs.inotify.max_user_watches=524288` instead. Never lower a higher value. Keep the guest running and reconnect. The VM can reset these values on restart.

If `AzureEdgeDesktop` is absent, approve a fresh install. AED verifies the new distribution before replacing a valid old `%LOCALAPPDATA%\AzureEdgeDesktop\wsl-registration` file. If the guest exists without its matching record, AED refuses to adopt it. Restore the matching guest and record from a trusted backup, or use another target.

Only to discard **your own verified disposable guest**, remove any Azure resources separately, back up needed files, finish guest work, close AED and verify its name. Then `wsl --unregister AzureEdgeDesktop` in PowerShell [permanently deletes the guest and its data](https://learn.microsoft.com/en-us/windows/wsl/basic-commands#unregister-or-uninstall-a-linux-distribution), not Azure resources. Once `wsl --list --verbose` confirms absence, you can remove only the registration file. Do not delete an unknown guest or shut down all WSL distributions.

For network cameras, check [WSL networking](https://learn.microsoft.com/en-us/windows/wsl/networking), multicast, VPN routing and firewall policy separately from snapshot and video playback.

For **AKS Edge Essentials** only, check `docker desktop kubernetes status` on the target PC if Docker Desktop is installed. AED requires a verified `disabled` result, not an empty container list. No Docker change is required for WSL.

### Read a Windows trace

In AED 1.1.1422 or later, select **Export redacted activity** or **Open saved logs**. Find `Windows run=` for the affected install or removal. Compare `seq` within that run only. Use `mode`, `stage`, `stageNo` and `event` to distinguish an SSH transfer, an administrator prompt, a running script and cleanup.

| Observation | What it means |
| --- | --- |
| `event=waiting` | Compare `stageMs`, `sinceOutputMs` and `sinceProgressMs`. A new log line does not necessarily mean a step advanced. |
| `event=heartbeat` | The host reported activity, not readiness. Check `heartbeatAgeMs` and the last progress change. |
| `event=deployment-phase` | Last recognized AKS Edge phase, such as host networking, Linux disk extraction or VM creation. |
| `event=deployment-stalled` | Heartbeats continued for ten minutes without an observed phase change. Check the host logs before retrying. |
| `probe` and `attempt` | The last reported unsuccessful readiness check. Not every attempt is logged. `remainingMs` and `idleRemainingMs` are limits, not completion estimates. |
| `event=cancel-requested` or `event=completion-unknown` | The process may still be running. Check the PC before starting another install. |

If the installation stopped, use the [Recovery terminal](./user-guide.md#recover-a-stopped-installation) in the same workspace. Review exported logs for identifying details before sharing them.

## 8. Installer exits immediately with exit code `2`

**Symptom:** Running `Azure-Edge-Desktop-Setup-<version>.exe /S` (or `--updated /S`) exits with code `2` without installing.

**Cause:** By design, the Windows installer requires interactive acceptance of the **Azure Edge Desktop Standalone EULA** on every fresh install and update and refuses silent `/S` installation. Run the installer interactively without `/S`.

## 9. Collecting diagnostics for bug reports

1. Open **Admin** › **Diagnostics** › **Generate app logs** to save a redacted `.log` file from AED.
2. For cluster-side AIO errors, run **Admin** › **Diagnostics** › **Generate AIO support bundle** to collect `az iot ops support create-bundle` output.
3. Attach the redacted `.log` file (never unredacted credentials) when opening an issue in `Azure-Samples/explore-iot-operations`.
