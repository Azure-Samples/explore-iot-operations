# Device preparation

This guide explains how **Azure Edge Desktop (AED)** prepares Linux devices, Windows x64 PCs and local WSL guests before connecting them to Azure Arc and Azure IoT Operations (AIO).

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
2. **Kernel limits (`sysctl`):** On a standalone Linux device AED configures `fs.inotify.max_user_instances` (`8192`), `fs.inotify.max_user_watches` (`524288`) and `fs.file-max` (`100000`). In WSL 2 it checks these minima without loading that tuning file into the shared kernel.
3. **K3s (`v1.33.6+k3s1`):** Installs single-node K3s with local-path storage and writes kubeconfig permissions cleanly for the target user (`~/.kube/config`).
4. **CLI tooling on the target:** Installs or verifies **Azure CLI** (`>= 2.70` with `connectedk8s` and `azure-iot-ops` extensions), **`kubectl`**, and **Helm**.
5. **Readiness verification:** Waits for the K3s node to reach `Ready` and records actual allocatable CPU and memory (`kubectl get node`) so later AIO steps can validate broker memory profile floors accurately.

## WSL 2 Preview on Windows 11

On ARM64 or x64 build 22621 or later, [use the local WSL route](./user-guide.md#d-try-wsl-2-on-this-pc). It runs native Ubuntu 24.04 and K3s with containerd, not Docker Kubernetes. Check systemd, 4 KB kernel pages, cgroups, storage and capacity **inside Ubuntu**. Aim for 4 CPUs, 16 GB total and 10 GB available RAM. WSL shares resources with other distributions. The Windows VM size selector does not apply.

Microsoft [lists ARM64 Ubuntu 24.04 with K3s](https://learn.microsoft.com/en-us/azure/iot-operations/deploy-iot-ops/overview-deploy#supported-linux-environments) but does not list WSL itself as a validated AIO environment. Use this route only for evaluation.

## Windows x86-64 PCs (AKS Edge Essentials)

For a Windows target (**Connect** › **New cluster** › **Windows**):

- **Architecture:** Windows 10/11 Pro, Enterprise, or IoT Enterprise, or Windows Server 2019/2022 on x86-64 (Windows ARM64 hosts are not supported as AKS Edge Essentials targets; you can still run AED on Windows ARM64 to manage remote Linux devices, remote Windows x86-64 PCs over SSH, or existing Arc clusters).
- **Virtualization:** Hyper-V enabled with hardware virtualization support.
- **Host capacity:** At least **4 logical processors** and **52 GB free** on the system drive. Allow **10,740 MiB** available at creation for the default 10 GiB VM or **8,692 MiB** for the evaluation VM. Both include a 500 MiB reserve.
- **VM profile:** 10 GiB by default or 8 GiB for low-traffic evaluation. The choice never resizes an existing guest.
- **Broker profile:** AKS Edge Essentials uses `Tiny`. The smaller VM requires a separate AIO evaluation acknowledgment and at least 8 GB allocatable on the node.
- **Docker Desktop:** The standard machine-wide installation can stay if its signed plugin confirms Kubernetes is disabled. An active or unknown state blocks this path.
- **Local vs SSH:** On **This PC**, AED runs with explicit elevation prompts where AKS Edge Essentials requires administrator rights. Over **SSH**, AED connects to OpenSSH on the remote Windows x86-64 host using the credentials you provide.
- **Concurrent work:** If another window may hold the same cluster, AED checks ownership before installing or removing it. This can require another administrator prompt. Wait for an unidentified Arc connection or another Windows change to finish.
- **Deployment progress:** VM deployment can take up to 120 minutes. A heartbeat does not mean that K3s is ready. See [Windows troubleshooting](./troubleshooting.md#7-remote-windows-ssh-install-appears-stalled-during-aks-edge-essentials-deployment).
