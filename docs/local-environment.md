# 本地开发环境、物理硬件与 WSL 服务盘点

采集时间为 2026-12-23（UTC+8）。数据来自 Windows 实际登录用户的 PowerShell、CIM 和存储接口，以及 Debian 默认用户和 root 的只读查询。版本和命令路径以采集时的终端为准。磁盘余量、端口和服务状态会变化。

## Virelia 的运行位置

| 环境 | 项目路径 | 用途 |
|---|---|---|
| Windows | `D:\resources\code\github\<仓库所有者>\Virelia` | 开发工具和 Windows 脚本 |
| WSL 工作入口 | `~/workspace/Virelia` → `/mnt/d/resources/code/github/loevc/Virelia` | 软链接，和 Windows 共用源码、配置及 Git 索引 |
| WSL 运行数据 | `/srv/virelia/data` | Linux 原生文件系统上的模型、数据库、上传文件和缓存 |

Windows 是唯一仓库。合并提交 `0568826` 保留两端历史，`d310130` 收录了 WSL 的 Qwen 配置。原 WSL 工作区和 Windows 重复数据均已在校验后删除。项目内的 `data/` 只保留目录占位，实际运行数据和后续备份以 `/srv/virelia/data/` 为准。详见[维护记录](runbooks/local-maintenance.md)。

## 物理机和存储

| 项目 | 实测 |
|---|---|
| 系统 | Windows 10 专业版 10.0.19045.6466 |
| 主板 | ASUS ROG STRIX Z790-A GAMING WIFI S，BIOS 2107，2025-11-28 |
| 处理器 | Intel Core i7-14700K，20 核 28 线程 |
| 内存 | 芝奇 F5-6400J3239G32G，32 GiB × 2，配置速率 6400 MT/s，采样时约 40 GiB 可用 |
| 显卡 | NVIDIA GeForce RTX 4070 Ti SUPER，16376 MiB，驱动 591.59，WSL 可识别 |
| 物理盘 | Samsung SSD 990 PRO 1TB，NVMe，Windows 报告 Healthy |
| C 盘 | NTFS，255.3 GiB，剩余 40.2 GiB |
| D 盘 | NTFS，675.5 GiB，剩余 143.5 GiB |
| Debian 虚拟盘 | D:\ai\sublinux\debian\ext4.vhdx，文件长度约 62.8 GiB |

C、D 共用一块物理盘，跨盘符复制不能防范整盘损坏。Debian 根文件系统显示 1007 GiB、已用 63 GiB、可用 894 GiB。扩容时受 D 盘实际余量制约，不能按 894 GiB 安排模型下载。

## Windows 开发工具

| 工具 | 默认命令及其他安装 |
|---|---|
| Git | 2.45.2.windows.1，D:\software\tool\git\Git |
| Go | 1.27.3 windows/amd64，D:\software\languageenv\golang\go1273，GOPATH 为 `%USERPROFILE%\go` |
| Java | JAVA_HOME 指向 D:\software\languageenv\java\jdk8，默认 8u411，同级另有 jdk11 11.0.27、jdk17 17.0.15、jre8 |
| Maven | D:\software\tool\maven 下有 3.5.3 和 3.9.8 的 mvn.cmd，当前 PATH 未找到 |
| Python | D:\software\virtual\miniconda，base 3.12.3，pip 24.0，Conda 24.4.0，uv 0.12.19 |
| Node.js | NVM for Windows，当前 20.18.0，npm 10.8.2，另有 18.20.8、24.24.0。pnpm 仅命中 Codex 附带路径 |
| C/C++ | CLion 自带 MinGW GCC 11.2.0，当前 PATH 未找到 gcc、cmake、make |
| .NET | Core 运行时 6.0.16、6.0.36、8.0.21，Desktop 6.0.36，dotnet 未列出 SDK |
| GPU 开发 | nvcc 12.1.105，CUDA_PATH 为 D:\software\tool\cuda\v12.1，cuDNN 头文件 9.2.1，未验证框架实际加载 |
| 其他 | 当前 PATH 未找到 rustc、cargo、Docker、kubectl、terraform、mysql、redis-cli、ollama |

Conda 另有 Orbitask（3.11.15）、aether_expand（3.12.5）、d2l（3.9.19）、hands-on-data-analysis（3.9.21）、stable_diffusion_webui（3.10.6）。

已登记 IDE 包括 VS Code 1.151.1、Android Studio 2024.2、CLion 2022.1.3、DataGrip 2022.1.5、GoLand / IDEA / WebStorm 2022.1.4、PyCharm 2022.1.4 和 2026.2.3、JetBrains Toolbox 3.8.1.0。

建议先记录项目使用的解释器、JDK 和构建工具，再评估旧版本。需要 Maven 时按项目指定版本。保留 CLion 自带编译器，先检查依赖它的 Go CGO 构建。不要把 Codex 注入的路径当作其他终端的默认配置。

## WSL 与容器

仅列出 Debian，WSL 2，WSL 版本 3.0.5.0，Debian 13 trixie，内核 6.18.58.1-microsoft-standard-WSL2。未发现用户 .wslconfig。/etc/wsl.conf 启用 systemd。可见 28 个逻辑处理器，内存约 31 GiB，交换区 8 GiB。

默认用户使用 Bash，属于 sudo 组，直接访问 Docker 套接字被拒。root 可直接运行 Docker。Git 2.47.3 可用。默认用户的登录环境未找到 Linux 原生 Python 3、Go、Java、Node、GCC、Make、CMake、Rust、nvcc。npm 来自挂载的 Windows 路径。按需补齐原生工具即可。

### 统一代理

Debian 的 loevc 和 root 终端、APT、Git、Docker Engine、Ollama、Open WebUI、vLLM 使用同一代理配置，初始地址为 `192.168.1.12:7890`，当前值以 `/srv/virelia/configs/proxy.env` 为准。Windows Git 维持原配置。详见[统一代理手册](proxy.md)。

### 系统服务与 Docker

运行中的 systemd 服务包括 containerd、docker、cron、dbus、getty、journald、logind、udevd 和两个用户管理器，未列出失败单元。Docker 和 containerd 已启用。Docker Engine 29.6.1，Compose 5.3.1，数据根 /var/lib/docker，默认 runc，已注册 nvidia，NVIDIA Container Toolkit 1.19.1-1。

### 运行中的容器

| 运行容器 | WSL 监听 | 重启策略 | 数据位置 |
|---|---|---|---|
| mysql8 · MySQL 8.0.46 | 所有 IPv4/IPv6 接口 3306 | always | /root/data/mysql8，686 MiB |
| redis · Redis 7.4 | 127.0.0.1:6379 | unless-stopped | /root/data/redis，36 KiB |
| nerine-document-ocr-ocr-1 · healthy | 127.0.0.1:8099 | unless-stopped | Nerine/services/document-ocr/bin-data 及 nerine-document-ocr_models 卷 |

Windows 侧以上端口由 wslrelay 在回环地址监听。未测试局域网连通性。若 MySQL 仅供本机使用，可先核对客户端，再考虑限制 WSL 绑定范围。

### 已停止的容器与本地数据

迁移后共 16 个容器。MySQL、Redis 和 OCR 运行中，10 个 Nerine MySQL 测试容器及 hello-world 已退出。Ollama 和 Open WebUI 使用原镜像重建，处于 created 状态，分别挂载 `/srv/virelia/data/ollama` 和 `/srv/virelia/data/open-webui`。vLLM 仅有镜像，Compose 使用 `/srv/virelia/data/vllm`。

## 存储占用与整理建议

1. 先核实 vllm/vllm-openai:v0.26.0 是否还要离线使用。该镜像显示 28.1 GB，是最大的单项候选。Ollama 8.06 GB、Open WebUI 7.01 GB 仍有关联容器。
2. Docker 报告 19 个镜像共 50.24 GB，其中可回收估算 30.99 GB。构建缓存 5.137 GB，其中约 514 MB 可回收。共享层、文件系统和 VHDX 分配会影响实际释放量，不能直接累加。/var/lib/containerd 约 50 GiB 与镜像统计有重叠。
3. 11 个本地卷共 2.09 GB，均有关联。先核实停止的 QA 容器和数据保留要求。数据库先做一致性备份，保留模型、WebUI 和 OCR 数据。避免全局清卷或手工删除容器存储目录。
4. 若目标是增加 Windows 可用空间，清理后分别复测 Docker、Debian 和 D 盘。WSL 内释放空间后，VHDX 文件可能仍维持原大小。迁移后的磁盘余量和开发缓存统计见[维护记录](runbooks/local-maintenance.md)。

## 复查命令

在 Windows PowerShell 中核对物理资源、工具路径和 WSL 版本。

```powershell
Get-CimInstance Win32_Processor | Select-Object Name, NumberOfCores, NumberOfLogicalProcessors
Get-CimInstance Win32_PhysicalMemory | Select-Object Capacity, ConfiguredClockSpeed
Get-PhysicalDisk | Select-Object FriendlyName, Size, HealthStatus
Get-Volume -DriveLetter C,D | Select-Object DriveLetter, Size, SizeRemaining
nvidia-smi --query-gpu=name,memory.total,driver_version --format=csv
Get-Command git,go,java,python,node,npm,mvn,nvcc -All -ErrorAction SilentlyContinue
wsl.exe --list --verbose
```

在 Debian 中核对资源和服务。Docker 命令需要有权访问 Docker 套接字的账户。

```bash
nproc
free -h
df -h / /mnt/c /mnt/d
systemctl list-units --type=service --state=running
systemctl --failed
ss -lntu
sudo docker ps -a
sudo docker compose ls -a
sudo docker system df
```
