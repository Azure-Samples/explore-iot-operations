# Azure Edge Desktop — Flux Arc-access manifest

This folder holds the single Kubernetes manifest used by **Azure Edge Desktop (AED)** for its **Set up access through Azure** action.

## What it does

When you connect AED to an existing Azure Arc-enabled Kubernetes cluster whose `aadProfile.enableAzureRBAC` is `false` and the cluster refuses your signed-in Microsoft Entra account with HTTP `403`, **Set up access through Azure** configures cluster access through Azure Resource Manager (`Microsoft.KubernetesConfiguration`) without requiring SSH:

1. Reuses the cluster's existing `microsoft.flux` extension (or installs `flux` in `flux-system` with a create-only PUT when none is installed).
2. Creates a per-account Flux configuration named `aed-arc-access-<object ID>` in `flux-system` pointing at this public repository (`branch: main`) **pinned to a specific immutable 40-character commit SHA**, with kustomization `access` at path `./tools/azure-edge-desktop/flux/access` (`prune: true`).
3. Applies [`access/cluster-role-binding.yaml`](./access/cluster-role-binding.yaml), substituting only `AED_OBJECT_ID` and `AED_USER_PRINCIPAL_NAME` via Flux `postBuild.substitute`, granting `cluster-admin` to that one signed-in account.

## Security and immutability

- **No secrets:** This folder contains no credentials, tokens, keys, or account identifiers. Flux reads it publicly without credentials.
- **Pinned commit SHA:** AED pins an exact Git commit SHA on `main`, so subsequent commits to `main` never alter what an existing AED binary applies.
- **Isolated folder:** `access/` contains only [`cluster-role-binding.yaml`](./access/cluster-role-binding.yaml) so the Flux kustomization reconciles only that single `ClusterRoleBinding`. Do not add unrelated manifests into `flux/access/`.

## Removing access

Choose **Remove access through Azure** inside Azure Edge Desktop, or delete the Flux configuration `aed-arc-access-<object ID>` on the Arc cluster in the Azure portal. Because the kustomization sets `prune: true`, Flux deletes the `ClusterRoleBinding` when the configuration is removed.
