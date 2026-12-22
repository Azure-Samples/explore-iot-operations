# Azure Edge Desktop changelog

Notable **Azure Edge Desktop (AED)** changes, newest first. A version listed here is not proof that the corresponding binary has been published in this repository. Check the [Releases page](https://github.com/Azure-Samples/explore-iot-operations/releases) for available downloads.

## [1.1.1425] - 2026-12-22

- **Camera management on AIO 2612:** AED waits for the Event Grid creation time when it isn't in the first response. Live Data shares this fix. If management setup stopped on versions 1.1.1421 through 1.1.1424, [retry with the same account](./docs/arc-and-aio.md#retry-camera-management-setup) without deleting the namespace. A live Enable has not been verified with this release.
- **WSL 2 Preview:** [Connect a dedicated Ubuntu 24.04 guest](./docs/user-guide.md#d-try-wsl-2-on-this-pc) on Windows 11 ARM64 or x64 for local K3s evaluation. WSL setup does not require Docker Desktop or its Kubernetes cluster.
- **Windows setup:** AKS Edge Essentials stays the default on eligible x64 editions. Its checks now distinguish a verified disabled Docker Desktop Kubernetes feature from a running or unverified cluster.
- On one Windows ARM64 PC, the packaged app prepared K3s in WSL 2 and reconnected after restarting AED. The node reported Ready. The shared kernel already met the [file and watch limits](./docs/troubleshooting.md#wsl-2-preview). This local test did not enroll Azure Arc or install Azure IoT Operations.

## [1.1.1424] - 2026-12-21

- **AKS Edge Essentials:** Choose the default 10 GiB VM or an 8 GiB evaluation VM. A new VM also needs a 500 MiB host reserve. Setup now reports deployment phases and checks interrupted attempts before retrying.
- **Cameras:** Improved Event Grid region checks and recovery, connector diagnostics and live video startup. A working snapshot is not proof of a live stream.

## [1.1.1423] - 2026-12-21

- Windows SSH setup explains a verified staging refusal before installation or removal.

## [1.1.1422] - 2026-12-20

- **Installation recovery:** Inspect the stopped attempt and run named checks in the [Recovery terminal](./docs/user-guide.md#recover-a-stopped-installation). **Resume** repeats the relevant checks and approvals. It does not replay a shell command.
- **Windows diagnostics:** [Trace a local or SSH run](./docs/troubleshooting.md#read-a-windows-trace) from staging and elevation through readiness, cancellation and cleanup. Compare elapsed time, recent output and progress within one attempt.
- **Desktop dependencies:** Fluent UI React components move from 9.75.0 to 9.75.3, React icons from 2.0.344 to 2.0.348 and `hls.js` from 1.7.4 to 1.7.5.

## [1.1.1421] - 2026-12-20

- **AIO 2612:** Latest uses `azure-iot-ops` 2.12.0 for GA 1.5.87 and preview 1.6.0-preview.115. Packaging checks both against Microsoft release metadata. A registry tag alone does not qualify a release.
- **Windows setup:** Choose preview or GA before **Install**. **Install AIO** through Arc remains a separate approval for the verified cluster and account.
- **Long waits and retry:** AKS Edge deployment can run for up to 120 minutes. After a timeout, check the PC before retrying. AED verifies the node, K3s, a fresh private kubeconfig and the API, not just the virtual disk.
- **Parallel devices:** **Workspaces** opens up to four windows with separate sign-ins, activity and cancellation. Use different devices and Azure resource groups.
- **Event Grid:** Review the namespace-wide MQTT session limit and management permission changes before enabling Live Data or management actions.

## [1.1.1419] - 2026-12-18

Eliminates large SSH `exec` stdin staging on remote Windows PCs for cache hits and SFTP-promoted runs, reuses SHA-256-verified on-disk host scripts across stages with zero-byte stdin (`-InputFormat None`), and bounds fallback stdin reads to 30 seconds:

- **Zero-stdin PowerShell execution & hash-verified on-disk reuse:** Empty-stdin PowerShell calls pass `-InputFormat None` and close channel input with zero bytes written. Each stage first checks `%ProgramData%\AioEdge\ssh` (enforcing non-link checks, admin-only ACLs, and held `FileShare.Read` handles through `ComputeHash` and child execution) so already-staged `windows-host.ps1` and `local-path-storage.yaml` run immediately with zero bytes transferred.
- **SFTP-first staging with SFTP-owned cleanup:** When files are missing or updated, AED uploads both files over SFTP into a unique `.aio-edge/stage-<nonce>` directory, verifies SHA-256 through opened handles before promoting them into admin-only `%ProgramData%\AioEdge\ssh`, holds read-locked verification streams through `-File` execution, and performs bounded best-effort non-recursive SFTP `unlink`/`rmdir` cleanup behind channel release.
- **30-second input-read fallback & `MaxSessions=1` recovery:** When SFTP is unavailable, fails before ready, or uploads outside `%USERPROFILE%`, AED closes the SFTP channel cleanly (preventing session-slot leaks on `MaxSessions=1` servers) and falls back to a stdin loader with a 30-second input-read deadline so stalled reads exit `3` instead of leaving orphaned `powershell.exe` processes.

## [1.1.1418] - 2026-12-18

Addresses the remote Windows SSH install hang reported during 1.1.1417 field testing on Windows 10 IoT Enterprise LTSC Build 19044, adds K3s readiness progress updates, hardens non-interactive Linux node commands, and improves Windows Install progress feedback:

- **Remote Windows SSH exact-length stdin staging & chunked writes:** The Windows SSH bootstrapper now reads the exact expected payload length (`ReadBlock`) instead of waiting for stdin EOF (while preserving SHA-256 verification, admin-only `%ProgramData%\AioEdge` ACLs, and junction refusal), flushes a verification progress line before starting the stage, and isolates the child host script with `-InputFormat None`. SSH PowerShell stdin now streams in 16 KiB backpressure-aware chunks (`drain`), requires completed writable input before accepting exit 0, cleans up timers/listeners on synchronous `exec` errors, and tolerates six missed keepalives.
- **Windows host script readiness progress, flushing & fail-closed node checks:** `windows-host.ps1` flushes stdout on step markers and heartbeats, emits a K3s readiness progress line on every third completed unsuccessful poll while polling continues, starts `aksee-deploy` immediately after elevation verification, suppresses interactive module confirmation prompts, uses `sudo -n` with explicit privileged-read and `grep` exit-code checks (`0` present, `1` absent, `>=2` read-error) on Linux node firewall and K3s issuer reads, verifies copied/edited K3s configuration before restarting K3s, and bounds storage `kubectl` calls with `--request-timeout=30s`.
- **Windows Install progress UX & transport error visibility:** The **Install** tab hides the stale license hint while an install is actively running and displays an accessible status spinner between steps when **Show details** is closed, while preserving safe SSH transport timeout errors instead of masking them.

## [1.1.1417] - 2026-12-18

Fixes three Windows AKS Edge Essentials onboarding issues reported from field testing on a 16 GB Windows IoT Enterprise PC:

- **Windows Install form live defaults & clear validation:** Connecting a Windows PC now pre-fills live editable Azure Arc defaults (`rg-aio-edge`, `aksee-edge`) once per target so signing in to Azure and accepting the AKS Edge Essentials license terms enables **Install** immediately without retyping. Cleared fields stay empty across sign-in and tab switches; untouched tenant/subscription IDs stay synced across sign-in and subscription switches while explicit mismatches block **Install** with a clear message; **Install** and **Remove** hold while Azure Arc access is busy or held; value-like placeholders are replaced with explicit `Required — ...` / `Sign in or enter ...` hints with blur-triggered validation, field-specific error messages, and clean grid alignment.
- **Windows AKS Edge Essentials 10 GiB available-memory floor:** The Windows host preflight now requires at least **10 GiB (`10,240 MiB`) of available memory** to match the `10,240 MiB` Linux VM (down from 16 GiB free, which blocked 16 GB Windows PCs), while keeping 4 logical processors, 52 GB free disk, and the 10 GB decimal allocatable cluster memory floor unchanged.

## [1.1.1416] - 2026-12-17

Initial landing of **Azure Edge Desktop** documentation and binary release workflow in `Azure-Samples/explore-iot-operations`.

### Highlights

- **Universal Windows installer (`ARM64` + `x64`):** Single per-user installer (`Azure-Edge-Desktop-Setup-1.1.1416.exe`, unsigned, no administrator rights required) that detects the Windows processor architecture automatically and refuses 32-bit Windows.
- **Approved Standalone EULA on install, updates, and inside the app:**
  - Installer presents the full **Azure Edge Desktop Standalone EULA** interactively on both fresh installations and updates (`--updated`), refusing silent `/S` installer invocations with exit code `2` while keeping `/S` support on the uninstaller.
  - Bundled into `resources\standalone-terms.txt` for offline viewing inside the app.
- **New Help tab (User manual + EULA):** Always-available **Help** sidebar tab containing:
  - A searchable offline **User manual** (ways to connect, device preparation, RAM and MQTT broker memory profiles for `Tiny` vs > 8 GB RAM, Azure Arc & AIO setup, demos, observability, Terminal & Ops, diagnostics and troubleshooting).
  - **License (EULA)** displaying the full bundled Standalone EULA, its verified SHA-256 fingerprint, an accessible **Copy EULA** button, and an expandable MIT open-source license notice.
- **Comprehensive edge target support:**
  - 64-bit Linux devices (Ubuntu 24.04 validated profile; Ubuntu 22.04/24.04/26.04/26.10, Debian 12/13, and Raspberry Pi OS 12/13 evaluation profiles with Raspberry Pi 5 boot repair).
  - Windows x86-64 PCs (local or over SSH) with AKS Edge Essentials.
  - Existing Azure Arc-enabled K3s clusters through Azure Arc Cluster Connect.
- **Built-in demos, optional observability, and Terminal & Ops:** OPC UA, MQTT, ONVIF/media cameras, ACSA, ONNX WebAssembly image recognition (matched to broker memory profile), Foundry Local inference, optional Azure Monitor + Managed Grafana observability, in-cluster Terminal, `k9s`, MQTT Viewer, camera live view, topic images, Use my own tools, and Files.
- **Detailed RAM & MQTT broker memory-profile documentation:** Explains why AED defaults to `Tiny` (`minCapacityMemoryGB=8`) even above 8 GB RAM, exact CLI replica/worker counts, AED planning floors (`8 / 10 / 12 / 16 GB`), AIO 2608+ admission floors (`8 / 10 / 10 / 10 GB`), Linux **Admin** › **Arc + AIO** profile selection vs fixed-`Tiny` flows, and per-profile ONNX models.
