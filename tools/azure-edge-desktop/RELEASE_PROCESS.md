# Azure Edge Desktop binary release process

Azure Edge Desktop (AED) lands in `Azure-Samples/explore-iot-operations` as a **binary-only GitHub Release** alongside the standalone documentation under `tools/azure-edge-desktop/`.

## Why binaries live on GitHub Releases (never in Git)

1. `Azure-Edge-Desktop-Setup-<version>.exe` is a universal ARM64 + x64 Windows installer (`~345 MB`), which exceeds GitHub's `100 MB` Git blob limit.
2. `.github/workflows/static.yml` deploys the repository tree to GitHub Pages on pushes to `main`; keeping binaries exclusively in GitHub Releases prevents bloating Git history and Pages deployments.

## Tag and asset naming conventions

| Item | Convention | Example |
| --- | --- | --- |
| Release tag | `azure-edge-desktop-v<X.Y.Z>` | `azure-edge-desktop-v1.1.1425` |
| Release title | `Azure Edge Desktop v<X.Y.Z>` | `Azure Edge Desktop v1.1.1425` |
| Installer asset | `Azure-Edge-Desktop-Setup-<X.Y.Z>.exe` | `Azure-Edge-Desktop-Setup-1.1.1425.exe` |
| Checksum asset | `SHA256SUMS.txt` | `<sha256>  Azure-Edge-Desktop-Setup-1.1.1425.exe` |

Never publish single-architecture test installers (`*-test-only.exe`).

## Pre-release checklist

Before creating a release:

1. Confirm `tools/azure-edge-desktop/CHANGELOG.md`, `tools/azure-edge-desktop/docs/`, and `tools/azure-edge-desktop/flux/access/cluster-role-binding.yaml` are merged on `main` and accurately describe the version being published.
2. Confirm the AED binary's pinned Flux Arc-access source (`branch: main`, path `./tools/azure-edge-desktop/flux/access`, and exact 40-character commit SHA on `Azure-Samples/explore-iot-operations`) matches a committed revision on `main` containing `tools/azure-edge-desktop/flux/access/cluster-role-binding.yaml`.
3. Verify the universal Windows installer passed:
   - Full automated test and security gates on the release source tree
   - Native Windows ARM64 smoke including **Help** › **User manual**, **Help** › **License (EULA)**, and clipboard copy
   - Interactive Windows installer qualification (fresh EULA Cancel/Accept, `--updated` EULA Cancel/Accept, `/S` and `--updated /S` exit-code `2` refusal, full installed file-hash parity including `resources\standalone-terms.txt`, visible launch, and clean `/S` uninstall)
4. Record the exact SHA-256 and byte size of `Azure-Edge-Desktop-Setup-<version>.exe` and the approved SHA-256 of the bundled Standalone EULA.

## Option A: Publish using the GitHub Actions workflow (recommended)

1. Open **Actions** › **Azure Edge Desktop Release** (`.github/workflows/azure-edge-desktop-release.yml`) and select **Run workflow**:
   - `action`: `create-release`
   - `version`: `<X.Y.Z>` (for example `1.1.1425`)
   - `installer_sha256`: 64-character SHA-256 of `Azure-Edge-Desktop-Setup-<version>.exe`
   - `installer_size_bytes`: exact byte length of the `.exe`
   - `eula_sha256`: 64-character SHA-256 of the bundled Standalone EULA
   - `draft`: `true`
2. Upload the qualified `Azure-Edge-Desktop-Setup-<version>.exe` to the newly created draft release (via the GitHub Releases UI or `gh release upload azure-edge-desktop-v<version> Azure-Edge-Desktop-Setup-<version>.exe --repo Azure-Samples/explore-iot-operations`).
3. Run **Actions** › **Azure Edge Desktop Release** again with `action: verify-release`, `version`, and `installer_sha256`. Confirm the workflow downloads both `Azure-Edge-Desktop-Setup-<version>.exe` and `SHA256SUMS.txt` and reports `Verified ... matches SHA-256 ...`.
4. Review the draft release notes and publish the release (`gh release edit azure-edge-desktop-v<version> --draft=false --repo Azure-Samples/explore-iot-operations`, or via the GitHub Releases UI).

## Option B: Publish directly with the GitHub CLI

```bash
VERSION="1.1.1425"
TAG="azure-edge-desktop-v${VERSION}"
ASSET="Azure-Edge-Desktop-Setup-${VERSION}.exe"

# Verify checksums locally first
sha256sum -c SHA256SUMS.txt

# Create draft release with both assets
gh release create "$TAG" "$ASSET" SHA256SUMS.txt \
  --repo Azure-Samples/explore-iot-operations \
  --title "Azure Edge Desktop v${VERSION}" \
  --notes-file release-notes.md \
  --draft

# Download back from GitHub and verify exact byte integrity before publishing
mkdir -p verify-download
gh release download "$TAG" --repo Azure-Samples/explore-iot-operations --dir verify-download
(cd verify-download && sha256sum -c SHA256SUMS.txt)
rm -rf verify-download

# Publish once verified
gh release edit "$TAG" --draft=false --repo Azure-Samples/explore-iot-operations
```

## Post-publish check

1. Confirm `Azure-Edge-Desktop-Setup-<version>.exe` and `SHA256SUMS.txt` are downloadable from `https://github.com/Azure-Samples/explore-iot-operations/releases/tag/azure-edge-desktop-v<version>`.
2. Confirm no working `.docx` license drafts or `*-test-only.exe` files were uploaded.
