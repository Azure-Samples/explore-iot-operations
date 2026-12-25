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

**Symptom:** AED refuses to start **Prepare cluster**, **Enable Arc + AIO**, or a demo installation because disk space or inodes are below threshold. **Set up everything** waits and names the disk, its free space and what setup needs.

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

**Symptom:** The setup stayed at the phase `node` until its limit, timed out or lost its connection. A repeated Install found a disk but no working cluster.

**Fix:**
- Use **AED 1.1.1426 or later**. Versions 1.1.1404 to 1.1.1425 could not finish creating the cluster on a PC reached over SSH. Update AED, connect to the PC again and select **Install**, also when the PC restarted since. You don't need to delete files by hand.
- If AED finds an unfinished setup, select **Remove it and install again**. After you confirm, it deletes only the unfinished cluster that AED told you about, and its disk. It keeps the download and starts a fresh Install. AKS Edge Essentials stays installed, unless it can't remove the cluster itself, as after a restart of the PC during the setup. AED then uninstalls it, and Install adds it again. If another unfinished cluster is there by then, AED removes nothing and offers **Install again**, which checks the PC anew. If the cluster there is complete, AED keeps it and goes on with it. An Azure Arc resource of the deleted cluster stays in Azure.
- If AED says **The unfinished cluster on this PC can't be identified, so it stays**, it couldn't read the setup's record or its disk. Select **Install again**. If it stays, **Remove** takes AKS Edge Essentials and its cluster away.
- If AED says **Another AKS Edge operation is active on the PC**, an earlier setup still works there. Wait a few minutes and select **Install** again. AED never ends a setup that may still be working.
- After a timeout or a lost connection, connect again and select **Install**. AED continues with a finished cluster and never creates a second VM beside the first. The deployment stage allows up to 60 minutes. Readiness checks wait up to 15 minutes for the node, K3s service, fresh private kubeconfig and Kubernetes API.
- AED never deletes a disk that it can't prove to be its own. Check what that disk holds before you delete it yourself.
- Select **Show details** on **Install** to see live step output, and verify that the SSH account is a member of the remote Windows PC's **Administrators** group.

If Install stops with **This computer needs kubectl and Helm first**, the Windows PC is unchanged. On the computer that runs AED, run `winget install Kubernetes.kubectl` and `winget install Helm.Helm`, restart AED and select **Install** again.

### WSL 2 Preview

Open **Admin** › **Diagnostics** › **Generate app logs**. Look for `WSL 2 stage=` and elapsed time. If WSL is off or too old, open **Connect** › **Install on this PC**, select **Check again**, then **Turn on WSL** or **Update WSL**. Also check network access to the Ubuntu packages. A successful connection is not proof that K3s or Azure Arc is ready.

At `limits`, AED checks kernel values that all WSL distributions share. A fresh WSL VM can have only 128 inotify instances. Your approval of **Set up Ubuntu** lets AED raise the two inotify limits when they are low. It never lowers a value. To check them, run `wsl -d AzureEdgeDesktop -u root --exec sysctl fs.inotify.max_user_instances fs.inotify.max_user_watches fs.file-max` in PowerShell. The minima are 8192 instances, 524288 watches and 100000 open files. If a value is unreadable or `fs.file-max` is low, setup stops: have the PC's owner check it.

There is no Linux password to enter. AED signs in with a new key for each connection. An Ubuntu that 1.1.1425 set up keeps its password, but AED no longer asks for it.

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
| `event=cancel-requested` or `event=completion-unknown` | The process may still be running. Connect again and select **Install**, which checks the PC first. |

If the installation stopped, use the [Recovery terminal](./user-guide.md#recover-a-stopped-installation) in the same workspace. Review exported logs for identifying details before sharing them.

## 8. Installer exits immediately with exit code `2`

**Symptom:** Running `Azure-Edge-Desktop-Setup-<version>.exe /S` (or `--updated /S`) exits with code `2` without installing.

**Cause:** By design, the Windows installer requires interactive acceptance of the **Azure Edge Desktop Standalone EULA** on every fresh install and update and refuses silent `/S` installation. Run the installer interactively without `/S`.

## 9. Collecting diagnostics for bug reports

1. Open **Admin** › **Diagnostics** › **Generate app logs** to save a redacted `.log` file from AED.
2. For cluster-side AIO errors, run **Admin** › **Diagnostics** › **Generate AIO support bundle** to collect `az iot ops support create-bundle` output.
3. Attach the redacted `.log` file (never unredacted credentials) when opening an issue in `Azure-Samples/explore-iot-operations`.

## 10. Installing AIO through Azure Arc stopped

**Symptom:** **Install AIO** on a Windows PC or an existing Arc cluster stopped before its end. Up to 1.1.1425 this happened every time, after AIO itself was created: AED asked the cluster for its list of all resource types, which is larger than AED accepts.

**Fix:** Update to 1.1.1426 or later and connect with the same account. Select **Check installation readiness**, then **Install AIO**. AED recognizes its own unfinished installation of the same AIO release, goes on from there and creates nothing twice.

## 11. "Your account can't use this cluster yet" on a Windows PC

**Cause:** Up to 1.1.1425, **Install** gave your account no role on the AKS Edge Essentials cluster. Another Azure account has none either.

**Fix:** Connect to the PC and select **Install** again. It keeps the cluster and what runs on it, and adds the access.

## 12. "Azure no longer has this device"

**Cause:** Someone deleted the device's Azure Arc registration or its resource group. Azure Arc and AIO on that cluster can't connect again. Up to 1.1.1425, **Set up everything** stopped there and **Resume** could not succeed.

**Fix:** Select **Set up again** on **Connect** and review what it deletes. See [Set up a device again](./user-guide.md#set-up-a-device-again-after-its-azure-arc-registration-was-deleted). On a Windows PC, **Install** stops with "Azure doesn't find this cluster's Arc registration": check the resource group in the Azure portal first, then select **Remove** and **Install**.

## 13. An OPC UA pump demo brings no data

**Symptom:** The demo says **Deployed**, but no pump data arrives and no pump is discovered.

**Cause:** AIO 1.6.0-preview.115 refuses an OPC UA server whose certificate it doesn't know. AED up to 1.1.1425 gave the pump servers none.

**Fix:** Update to 1.1.1426 or later. The demo then reads **Partially deployed**. Select **Deploy**, which adds the certificate and waits until AIO reports the server as connected. If it stops, its message says why and what to do next, often **Remove**, then **Deploy**.

## 14. A demo on a Windows PC stopped

**Cause:** The connection through Azure Arc ended, for example because the computer went to sleep, AED was closed or the network changed. AED stops the demo then, because it can't tell which change still arrived.

**Fix:** Connect again and select the same action again. **Deploy** goes on with what is there, and **Remove** cleans up.

## 15. "The device has no free CPU for pod"

**Cause:** The pods on the cluster ask for all of its processors together. Policies of your subscription can add agents, such as Microsoft Defender or Azure Policy, and each one asks for a part of a processor.

**Fix:** Remove demos that you don't use, then select **Deploy** again. On a Windows PC, the 10 GiB VM has 4 processors and an existing VM can't be resized. For more, select **Remove**, then **Install** with **16 GiB**, which has up to 8.

## 16. Remove of a demo stops and names one of its parts

**Symptom:** **Remove** says "Another tool holds this demo's *kind* *name*.", "The *kind* *name* may not be this demo's." or "The *kind* *name* isn't this demo's any more." **Deploy** can say the first two when a demo already runs.

**Cause:** Somebody took over, replaced or unmarked that part after **Deploy**, for example with Helm or Flux. It may still use the demo's other parts, so AED stops. In most cases it hasn't changed anything by then.

**Fix:** Do what the message says, then select the same button again. It goes on from there.

- **A resource in Azure:** Delete it in the Azure portal if nothing uses it.
- **An object on the cluster:** If nothing uses it, remove it with the tool that holds it, or by hand. ⚠️ ARM BYPASS REQUIRED: not solvable from ARM.
- **"The demo was deployed again meanwhile.":** Somebody started **Deploy** of the same demo, for example on another computer. Select **Remove** again to remove it, or **Deploy** to complete it.
- **"Azure doesn't show yet whether the *kind* *name* is gone.", "The answer about the *kind* *name* is incomplete" or "answered too slowly":** Azure needs a moment, or the connection is busy. Wait a minute, then select **Remove** again.
- **"It's unknown whether this demo installed the Arc extension inference-operator.":** Azure never confirmed who installed it. The demo's model is already removed then. If nothing else on the cluster uses Foundry Local, delete it in the Azure portal, under **Extensions** of the connected cluster.
- **"Kept the Arc extension azure-arc-containerstorage":** From 1.1.1426, AED counts ACSA as the demo's only if Azure confirmed that the demo installed it. If you installed ACSA yourself, or the demo's install was interrupted, it stays. Delete it in the same place if nothing uses it.
- **"The Pod *name* still uses this demo's *kind* *name*.":** Somebody else's Pod reads the demo's settings, matches its Service or uses its server's certificate. Ask the owner of that Pod's workload to stop using them. If you only delete the Pod, its workload can start it again.
- **"The Pod *name* wasn't gone within 3 minutes.":** AED deletes what a Pod uses only once that Pod is gone. On a busy device this takes longer. Select **Remove** again to keep waiting.

## 17. The camera clips demo uploads nothing to Azure

**Symptom:** The media connector with ACSA demo runs, but its container `media-acsa` stays empty. The demo's last line says "ACSA still signs in as its earlier installation."

**Cause:** This demo already uploaded files within the last day, and you removed ACSA and deployed it again since. The new installation uses the earlier one's sign-in until that expires, at most 24 hours after it was issued. Azure Storage refuses it. AED can't change that.

**Fix:** Wait until the time that the demo's last line names, or 24 hours if it names none. Until then the files collect in the demo's 2 GiB volume. **Remove** works at any time and deletes the files that weren't uploaded yet. Up to 1.1.1425, **Remove** waited for them and stopped: update AED, then select **Remove** again.

## 18. Containers restart with exit code 139 on Ubuntu 26.04 or later

**Symptom:** The OPC UA demos, AIO's connector for OPC UA or ACSA restart again and again.

**Cause:** The kernel stops containers from signaling their own processes, and .NET ends there. K3s's containerd doesn't have containerd's fix for it yet.

**Fix:** Use 1.1.1426 or later. Connect to the device. If **Environment status** offers **Install missing host tools**, select it. AED adds that fix for its K3s, and the containers recover within a few minutes. If AED asks for a restart, restart the device once that's safe. If the button is missing or the problem continues, ask the device's administrator to check the AppArmor profile `cri-containerd.apparmor.d`: it needs containerd's two newer rules.

## 19. An ACSA demo stops with "Remote I/O error"

**Symptom:** An ACSA demo says "This kernel breaks folders on ACSA's volumes.", or the media connector with ACSA demo stops uploading with "Remote I/O error" or "filesystem error".

**Cause:** Since version 6.19, Linux asks every NFS server for directory delegations. ACSA's file server answers that with an error. The kernel of Ubuntu 26.04 and later does this, and so does the newer kernel that Ubuntu 24.04 offers. The files stay.

**Fix:** With 1.1.1426 or later, select **Install missing host tools** in **Environment status**. AED turns that request off, and uploads go on. If they don't, save the files that you need, then select **Remove** and **Deploy** for that demo: **Remove** deletes its files. If the device has an NFS option of its own for this, ask its administrator to set `directory_delegations=N`. Over a connection through Azure Arc alone, AED can't check this.

## 20. "Evaluation acknowledgment needed"

**Cause:** The device runs as an unsupported evaluation, such as Ubuntu 26.10 or Raspberry Pi OS, and this computer hasn't acknowledged that yet, for example because another computer set the device up.

**Fix:** Select **Acknowledge evaluation** in **Environment status**, tick the acknowledgment and select **Acknowledge and check**. This computer then remembers it. Up to 1.1.1425, the button went away after about a second when the device was signed in to Azure: update AED.

## 21. A removal or a reset says that the resource group is back or another one

**Symptom:** **Remove this environment** or **Reset to fresh** stops with "Resource group *name* isn't the one that your …" or "… is back in Azure".

**Cause:** Somebody created a resource group of that name again since you reviewed it. AED deletes nothing in it.

**Fix:** Select **Review removal**, or **Scan again** for a reset, to see what is there now. If the message says that AED "couldn't list what resource group *name* holds", Azure didn't answer twice. Nothing was deleted in it. Try again later.
