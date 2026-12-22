# Security model

**Azure Edge Desktop (AED)** is designed to run on a local Windows workstation under your own user identity, keeping credentials isolated and requiring explicit approval for mutating actions.

## 1. Credential and identity isolation

- **Workspaces:** Each window has an isolated renderer, protected operator profile and journal. Windows belong to the same OS account, not different security principals. Trusted hosts and settings remain private to each slot on this computer. Adoption records are shared so a different window cannot bypass cleanup protections. Unconfirmed Arc cleanup prevents slot reuse until restart.
- **No workstation Azure CLI copying:** AED never copies your local `~/.azure` directory or refresh tokens onto a remote Linux edge device. Linux targets authenticate independently via Microsoft Entra device code sign-in.
- **No plaintext secrets in memory-only SSH fields:** SSH passwords, private-key passphrases, and `sudo` passwords stay in memory only, use `autocomplete="off"`, and are never written to `%APPDATA%\AIO Edge Desktop` or diagnostic logs.
- **Trusted SSH host keys:** On first connection to a network SSH target, AED displays the host key fingerprint for verification and saves trusted fingerprints locally under `%APPDATA%\AIO Edge Desktop`. If a host key changes unexpectedly, AED refuses to connect until you review and resolve the mismatch.
- **WSL 2 Preview:** With approval, AED prepares the dedicated `AzureEdgeDesktop` Ubuntu distribution and its `aed` sudo account. The bootstrap runs as root inside that guest. AED verifies the registration and host key, and uses a private SSH stream without an incoming SSH port. The Linux password authorizes login and sudo for that connection. Use a trusted Windows account: the Windows user controls the guest and WSL can mount Windows drives.
- **Short-lived MQTT tokens:** **MQTT Viewer** mints short-lived Kubernetes ServiceAccount tokens (`K8S-SAT`) over TLS instead of creating static broker passwords.

## 2. Explicit approvals and ARM-first operations

- **Checks before changes:** AED inspects a Linux device when it connects. Review **Environment status** before setup. A host check can stage a script and request elevation. A diagnostic result does not authorize installation or cleanup.
- **Event Grid:** [Retrying camera management setup](./arc-and-aio.md#retry-camera-management-setup) requires a new approval. The recovery check can use Azure's recorded creator name, not an immutable account ID. Verify the instance and namespace if names have been reused. AED cannot prevent changes by another writer after its last read.
- **[Recovery terminal](./user-guide.md#recover-a-stopped-installation):** This prompt accepts named checks, not arbitrary shell input. It does not inherit the stopped process's privileged shell or copy its credentials. Device checks match the target, action and start time. Cluster checks verify the cluster identity before and after reading status. The transcript stays in memory; activity records the check name and outcome, not the typed text. **Resume** returns to the operation's checks and approvals.
- **User-approved mutations:** Installing K3s, changing Raspberry Pi 5 boot settings, onboarding Azure Arc, creating AIO instances, installing demos, enabling observability, and running **Reset to fresh** all require explicit user clicks and confirmation.
- **ARM-first control plane:** Azure Arc and Azure IoT Operations lifecycle operations execute through Azure Resource Manager (`az connectedk8s`, `az iot ops`) rather than ad hoc cluster patches. For Arc-only clusters without Azure RBAC, **Set up access through Azure** creates a per-account Flux configuration (`aed-arc-access-<object ID>`) pinned to an exact commit SHA of [`../flux/access/cluster-role-binding.yaml`](../flux/access/cluster-role-binding.yaml) — no credentials in Git, no arbitrary manifests, and automatic pruning when removed. Where a cluster-side helper action cannot be solved through ARM (such as deploying local demo simulators), AED discloses the action clearly before running it.

## 3. Standalone EULA and Windows installer trust

- **Per-user installation (no admin rights):** `Azure-Edge-Desktop-Setup-<version>.exe` installs only for the current Windows user under `%LOCALAPPDATA%\Programs\aio-edge-desktop\`.
- **Mandatory interactive EULA on fresh install and updates:** Both fresh installs and upgrades (`--updated`) present the full **Azure Edge Desktop Standalone EULA** and require interactive acceptance before copying files. Silent installer invocations (`/S` or `--updated /S`) exit immediately with exit code `2` without installing or overwriting an existing installation. The uninstaller keeps `/S` support for clean removal.
- **Bundled offline EULA inside the app:** The installer stages the exact approved Standalone EULA at `resources\standalone-terms.txt` inside the app directory. When you open **Help** › **License (EULA)**, AED reads only that verified regular file inside its own `resources` directory (refusing symlinks, path traversal, or oversized files), computes and displays its live **SHA-256** digest, and lets you copy the exact text via **Copy EULA**.
- **Electron hardening:** Renderer windows use context isolation and sandboxing, with Node integration disabled, a strict Content Security Policy and web permissions denied by default. The packaged app ignores `NODE_OPTIONS`, disables `RunAsNode` and loads only its integrity-checked application archive. Command-line inspector support remains enabled for packaged-app testing.
- **Unsigned installer notice:** Current Windows release installers are unsigned. Always verify `Azure-Edge-Desktop-Setup-<version>.exe` against the release's `SHA256SUMS.txt` (`Get-FileHash -Algorithm SHA256`) before running it, and follow your organization's endpoint-trust policy.

## 4. Redacted diagnostics

When you generate diagnostics via **Admin** › **Diagnostics** › **Generate app logs**, AED applies redaction filters to strip bearer tokens, SAS signatures, passwords, SSH private keys, Key Vault secrets, and connection strings before saving the `.log` file. Review any diagnostic export before sharing it externally.
