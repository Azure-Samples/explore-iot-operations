# Azure Edge Desktop changelog

All notable changes to **Azure Edge Desktop (AED)** binary releases published in `Azure-Samples/explore-iot-operations` are recorded here, newest first.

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
