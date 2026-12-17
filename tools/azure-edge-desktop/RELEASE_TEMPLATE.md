# Azure Edge Desktop v__VERSION__

Binary release of **Azure Edge Desktop (AED)** for Windows (ARM64 and x64).

## Download

| Asset | Purpose |
| --- | --- |
| [`__ASSET__`](https://github.com/__REPO__/releases/download/__TAG__/__ASSET__) | Universal Windows installer (ARM64 + x64, unsigned, __SIZE__) |
| [`SHA256SUMS.txt`](https://github.com/__REPO__/releases/download/__TAG__/SHA256SUMS.txt) | Expected SHA-256 checksum |

- **Installer SHA-256:** `__SHA256__`
- **Bundled Standalone EULA SHA-256:** __EULA_SHA256__

## Verify before installing

```powershell
Get-FileHash .\__ASSET__ -Algorithm SHA256
```

Confirm the output matches `__SHA256__` before launching the installer.

## Install and licensing notes

- Runs per-user without administrator rights (`%LOCALAPPDATA%\Programs\aio-edge-desktop\`).
- Presents the **Azure Edge Desktop Standalone EULA** interactively on both fresh installations and updates (`--updated`). Silent installer invocations (`/S`) exit with code `2` without installing; the uninstaller retains `/S` support.
- Open **Help** › **User manual** for offline documentation (including RAM and MQTT broker memory profiles) and **Help** › **License (EULA)** to view or copy the bundled agreement and verify its SHA-256 offline.
- Full documentation: [tools/azure-edge-desktop/README.md](https://github.com/__REPO__/blob/__TAG__/tools/azure-edge-desktop/README.md)
- Changelog: [tools/azure-edge-desktop/CHANGELOG.md](https://github.com/__REPO__/blob/__TAG__/tools/azure-edge-desktop/CHANGELOG.md)
