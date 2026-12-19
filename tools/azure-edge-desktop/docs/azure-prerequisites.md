# Azure prerequisites

**Azure Edge Desktop (AED)** operates entirely under your signed-in Microsoft Entra / Azure account — no backend service or shared service principal is required. Before enabling Azure Arc and Azure IoT Operations (AIO), ensure your Azure subscription and account have the following resource providers and RBAC roles.

## Required Azure resource providers

AED automatically checks and registers missing resource providers when your account has permission to register them on the subscription (`Microsoft.Resources/subscriptions/providers/register/action`). If your organization pre-registers providers centrally, register these namespaces on the target subscription:

```bash
for ns in \
  Microsoft.ExtendedLocation \
  Microsoft.Kubernetes \
  Microsoft.KubernetesConfiguration \
  Microsoft.IoTOperations \
  Microsoft.DeviceRegistry \
  Microsoft.SecretSyncController \
  Microsoft.KeyVault \
  Microsoft.Storage \
  Microsoft.Edge \
  Microsoft.Authorization \
  Microsoft.Monitor \
  Microsoft.Dashboard \
  Microsoft.OperationalInsights \
  Microsoft.AlertsManagement \
  Microsoft.Insights \
  Microsoft.Relay; do
  az provider register --namespace "$ns"
done
```

> [!NOTE]
> `Microsoft.Monitor`, `Microsoft.Dashboard`, `Microsoft.OperationalInsights`, `Microsoft.AlertsManagement`, and `Microsoft.Insights` are only needed when you enable optional **Observability** (Azure Monitor Managed Prometheus and Azure Managed Grafana).

## Required Azure RBAC roles

### Core Arc + AIO setup (resource group scope)

| Role | Why AED needs it |
| --- | --- |
| **Contributor** (or equivalent custom role) on the target resource group | Create/update the Arc-enabled Kubernetes cluster, Key Vault, Schema Registry, Storage account, ADR Namespace, Arc Site, and AIO instance |
| **Role Based Access Control Administrator** (or **User Access Administrator** / **Owner**) on the target resource group | Assign least-privilege roles during setup (Arc cluster access, Key Vault Secrets Officer, Schema Registry / Storage / ADR Namespace permissions, and Operations Experience access) |
| **Kubernetes Cluster - Azure Arc Onboarding** | Required when onboarding a new cluster with `az connectedk8s connect` if not already covered by Contributor/Owner |

### Existing Arc cluster only (no new AIO install)

If AIO is already installed on an existing Arc-enabled cluster and you only want to inspect status, view demos, and use **Terminal & Ops**:

- **Reader** on the resource group / Arc cluster resource
- **Azure Arc Kubernetes Cluster Admin** (or **Azure Arc Kubernetes Writer** / **Viewer**, matching the permissions you want in `Terminal`, `k9s`, and `MQTT Viewer`)

### Optional Observability

When deploying optional **Observability** (Azure Monitor workspace + Azure Managed Grafana):

- **Monitoring Contributor** and **Grafana Admin** (assigned automatically during setup when your account can create role assignments on the resource group)

## Network egress from the edge device

Edge devices running K3s, Azure Arc, and AIO need outbound HTTPS (`443/TCP`) access to:
- Microsoft Entra ID (`login.microsoftonline.com`) and Azure Resource Manager (`management.azure.com`)
- Microsoft Artifact Registry (`mcr.microsoft.com`) and Azure Arc / Kubernetes endpoints documented in [Azure Arc-enabled Kubernetes network requirements](https://learn.microsoft.com/azure/azure-arc/kubernetes/network-requirements)

No inbound internet ports are required on the edge device.
