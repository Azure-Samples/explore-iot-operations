# Terminal & Ops

**Terminal & Ops** gives you built-in operational tools for any connected Linux device, Windows AKS Edge Essentials PC, or existing Azure Arc-enabled cluster — without manually copying kubeconfigs or installing local Kubernetes CLIs.

## Available tools

| Tool | What it does |
| --- | --- |
| **Terminal** | Interactive shell inside your cluster toolbox (or pre-cluster device shell on Linux before K3s is installed) with `kubectl`, `helm`, `jq`, and `mqttui` ready to use |
| **`k9s`** | Live terminal UI for inspecting pods, deployments, events, logs, and AIO CRDs across namespaces |
| **MQTT Viewer** | Launches `mqttui` wired directly to the AIO MQTT broker over TLS using a short-lived Kubernetes ServiceAccount token (`K8S-SAT`) — zero plaintext credentials |
| **Camera live view** | Streams live frames from deployed ONVIF / media camera demo connectors right inside AED |
| **Show an image from a topic** | Subscribes to an MQTT image topic (for example from ONNX image-recognition demos) and renders incoming JPEG/PNG payloads live |
| **Use my own tools** | Shows ready-to-paste local commands (and temporary kubeconfig / port-forward helpers) to attach your own `kubectl`, `k9s`, or MQTT Explorer |
| **Files** | Browse and inspect device files or cluster persistent volumes safely from the desktop UI |

## How sessions connect by target type

| Target type | How Terminal & Ops runs |
| --- | --- |
| **Linux device (after K3s + toolbox)** | Connects over your trusted SSH session into the cluster's read/ops toolbox environment |
| **Linux device (before K3s)** | Opens a direct device shell over SSH so you can inspect logs or host configuration |
| **WSL 2 Preview** | The device shell runs as `aed` over a private local SSH connection. **Restart device** is unavailable. If Ubuntu needs a restart, finish work, disconnect and restart only the `AzureEdgeDesktop` distribution from Windows. |
| **Windows PC (AKS Edge Essentials)** | Works through Azure Arc once **Install Azure IoT Operations** on **Install**, or **Connect through Arc** on **Azure Arc**, has connected to the PC's cluster |
| **Existing Arc cluster** | Uses **Azure Arc Cluster Connect** (`az connectedk8s proxy`) under your signed-in Azure identity to attach an ephemeral session pod — no SSH or inbound firewall ports required |

## Safety and cleanup

- **Short-lived tokens:** MQTT Viewer mints scoped `K8S-SAT` tokens on demand rather than writing static broker secrets to disk.
- **Session teardown:** Closing a console tab cleanly terminates the underlying PTY, port-forward, or Arc proxy process so no orphaned background tunnels remain on your workstation.
- **Redacted diagnostics:** Command output captured into **Admin** › **Diagnostics** › **Generate app logs** passes through AED's secret redactor before writing to disk.
