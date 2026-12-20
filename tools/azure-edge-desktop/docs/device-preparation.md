# Device preparation

This guide explains how **Azure Edge Desktop (AED)** checks and prepares 64-bit Linux edge devices and Windows x86-64 PCs before connecting them to Azure Arc and Azure IoT Operations (AIO).

## Linux target profiles

AED supports 64-bit Linux (**ARM64** and **AMD64**). 32-bit ARM (`armv7l` / ARM32) is refused because K3s and Azure IoT Operations require 64-bit Linux.

| Profile | Distributions | Hardware requirements | Behavior in AED |
| --- | --- | --- | --- |
| **Validated** | Ubuntu 24.04 (including NVIDIA Jetson AGX Orin on JetPack 7.2.1) | ≥ 4 CPUs, ≥ 16 GB total RAM, ≥ 10 GB available RAM, ≥ 10 GB allocatable cluster memory | Ready immediately without extra acknowledgment |
| **Evaluation** | Ubuntu 22.04, 24.04, 26.04, 26.10; Debian 12, 13; Raspberry Pi OS 12, 13 | ≥ 4 CPUs, ≥ 8 GB allocatable cluster memory (for `Tiny` broker) | Requires explicit **Evaluation acknowledgment** checkbox before setup |

> [!NOTE]
> Even on hosts with 16 GB, 32 GB, or more RAM, **Set up everything** defaults to the **`Tiny`** MQTT broker memory profile (`minCapacityMemoryGB=8`) so single-node edge devices retain headroom for demos and optional observability. To choose **`Low`**, **`Medium`**, or **`High`** on a Linux device with more than 8 GB of RAM, prepare the cluster first and select **Broker profile** under **Admin** › **Arc + AIO** before running **Enable Arc + AIO**. See [Broker memory profiles and RAM](./arc-and-aio.md#broker-memory-profiles-and-ram).

## Storage safety floors

Before installing K3s, AIO, or demo workloads, AED verifies the target root filesystem (and `/var/lib/rancher` when mounted separately):

- At least **10 GiB free space**
- At least **20% free disk capacity**
- At least **10% free inodes**

If storage falls below any floor, AED refuses the mutating step with exact current numbers so you can reclaim space before modifying the device.

## Raspberry Pi 5 boot repair

Raspberry Pi 5 devices running Raspberry Pi OS or Ubuntu frequently boot with `16 KB` kernel pages or missing memory cgroups, which prevents K3s and AIO pods from starting.

On an eligible Raspberry Pi 5, preparation can repair missing memory cgroups or switch from a 16 KB-page kernel to an installed 4 KB-page kernel. Other incompatible page sizes require manual review.

1. Review the preparation approval. It covers the required boot changes, one restart and automatic reconnection.
2. AED backs up the affected files. When needed, it adds `cgroup_memory=1 cgroup_enable=memory` to the boot command line or selects `kernel=kernel8.img` for 4096-byte pages. During this repair it can also enable the PCIe connector. If the repair could not start, review the message before selecting **Fix & restart** when offered.
3. AED reconnects over SSH and verifies the boot changes before continuing. If it times out, use **Resume recovery** on the recovery card for the same device.

## What Prepare cluster installs on Linux

When you approve **Prepare cluster** (or **Set up everything**), AED runs an idempotent sequence on the Linux device:

1. **System prerequisites:** Verifies 64-bit kernel, cgroups v2 / memory cgroup, `curl`, `jq`, `ca-certificates`, and storage floors.
2. **Kernel limits (`sysctl`):** Raises `fs.inotify.max_user_instances` (`8192`) and `fs.inotify.max_user_watches` (`524288`) so AIO pods and Arc agents do not exhaust file watches.
3. **K3s (`v1.33.6+k3s1`):** Installs single-node K3s with local-path storage and writes kubeconfig permissions cleanly for the target user (`~/.kube/config`).
4. **CLI tooling on the target:** Installs or verifies **Azure CLI** (`>= 2.70` with `connectedk8s` and `azure-iot-ops` extensions), **`kubectl`**, and **Helm**.
5. **Readiness verification:** Waits for the K3s node to reach `Ready` and records actual allocatable CPU and memory (`kubectl get node`) so later AIO steps can validate broker memory profile floors accurately.

## Windows x86-64 PCs (AKS Edge Essentials)

For a Windows target (**Connect** › **New cluster** › **Windows**):

- **Architecture:** Windows 10/11 Pro, Enterprise, or IoT Enterprise, or Windows Server 2019/2022 on x86-64 (Windows ARM64 hosts are not supported as AKS Edge Essentials targets; you can still run AED on Windows ARM64 to manage remote Linux devices, remote Windows x86-64 PCs over SSH, or existing Arc clusters).
- **Virtualization:** Hyper-V enabled with hardware virtualization support.
- **Host capacity:** At least **10 GiB (`10,240 MiB`) of available memory** for the `10,240 MiB` Linux VM (Microsoft's quickstart prerequisites list 16 GB available; AED checks for 10 GiB available so 16 GB Windows PCs can install), **4 logical processors**, and **52 GB free** on the system drive.
- **VM profile:** AED deploys the AKS Edge Essentials K3s quickstart profile with a **`10,240 MiB` (`10 GiB`)** Linux VM.
- **Broker profile:** Windows AKS Edge Essentials uses the fixed **`Tiny`** MQTT broker memory profile so the `10 GiB` VM retains enough headroom for AIO system pods, demos, and optional observability.
- **Local vs SSH:** On **This PC**, AED runs with explicit elevation prompts where AKS Edge Essentials requires administrator rights. Over **SSH**, AED connects to OpenSSH on the remote Windows x86-64 host using the credentials you provide.
- **Concurrent work:** If another window may hold the same cluster, AED checks ownership before installing or removing it. This can require another administrator prompt. Wait for an unidentified Arc connection or another Windows change to finish.
- **Deployment progress:** VM deployment can take up to 120 minutes. A heartbeat does not mean that K3s is ready. See [Windows troubleshooting](./troubleshooting.md#7-remote-windows-ssh-install-appears-stalled-during-aks-edge-essentials-deployment).
