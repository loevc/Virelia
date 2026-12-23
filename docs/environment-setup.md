# Windows、WSL 与 Docker 安装配置手册

本机记录日期为 2026-12-23。按 **Windows → WSL → Docker → 应用容器** 的顺序复建。版本号是采集值，安装步骤是复建方案，未在空白系统上整机重装。历史版本可能需要从官方归档下载，安装前核对架构、签名和校验值。

| 入口 | 安装内容 | 主要配置位置 |
|---|---|---|
| [Windows](#windows) | 语言、IDE、构建工具、GPU | `D:\software`、用户环境变量 |
| [WSL](#wsl) | Debian、systemd、基础工具 | `/etc/wsl.conf`、`/etc/apt/` |
| [Docker](#docker) | Engine、Compose、代理、GPU、网络 | `/etc/docker/daemon.json`、systemd drop-in |
| [应用容器](#应用容器) | MySQL、Redis、OCR、Ollama、Open WebUI、vLLM | WSL 挂载目录、各项目 Compose 文件 |

**已有机器先执行文末验收。** 新装命令会写配置或创建容器，不能整篇连续执行。Windows 主仓库为 `D:\resources\code\github\loevc\Virelia`，WSL 的 `/home/loevc/workspace/Virelia` 是同一仓库的软链接。Linux 运行数据独立存放在 `/srv/virelia/data`。密码、令牌、私钥和实际代理主机不写入仓库。

## Windows

本机 Windows 10 专业版 x64，构建 19045.6466。下文在 PowerShell 操作。通过“编辑账户的环境变量”逐项添加用户变量和 Path 条目。先检查系统 Path 是否已有同一项，避免覆盖整个 Path。安装后重开终端，用 `Get-Command java,python,node,go,git -All` 检查优先级。

### Git、Go 与 C/C++

| 本机环境 | 安装与配置 | 验证 |
|---|---|---|
| Git for Windows 2.45.2 | 从 [Git for Windows](https://git-scm.com/downloads/win) 安装到 `D:\software\tool\git\Git`，将其 `cmd` 加入 Path。按自己的身份配置 Git 用户名和邮箱。Windows 主仓库根目录执行 `git config --local core.autocrlf true`，仓库的 `.gitattributes` 为 Shell 指定 LF | `git --version`、`git config --show-origin --get core.autocrlf` |
| Go 1.27.3 amd64 | 从 [Go 下载页](https://go.dev/dl/) 选 Windows amd64 ZIP，将内层 go 目录放在 `D:\software\languageenv\golang\go1273`。将其 `bin` 加入 Path。GOPATH 为 `%USERPROFILE%\go`，安装的命令在 `%GOPATH%\bin`。让 Go 自动识别 GOROOT | `go version`、`go env GOROOT GOPATH CGO_ENABLED` |
| MinGW GCC 11.2.0 | 安装下面的 CLion，在 Settings → Build, Execution, Deployment → Toolchains 选 Bundled MinGW。终端按需加入 `D:\software\ide\jetbrains\clion\CLion 2022.1.3\bin\mingw\bin`。本机常规终端 CGO_ENABLED 采样为 0，需 CGO 的构建可在单个会话设置 `$env:CGO_ENABLED='1'` | `gcc -dumpfullversion`、`go env CC CGO_ENABLED` |

### Java 与 Maven

1. 从 [Oracle Java 归档](https://www.oracle.com/java/technologies/downloads/archive/) 获取对应 Windows x64 JDK，按授权条件安装。也可选择兼容发行版，但供应商和补丁号可能不同。三个 JDK 独立存放，目录下应直接有 `bin\javac.exe`。
2. 设置 `JAVA_HOME=D:\software\languageenv\java\jdk8`。Path 使用 `%JAVA_HOME%\bin`。本机另有 jre8 和 Oracle javapath，若版本不符，检查 `where.exe java` 的首项。
3. 从 [Maven 归档](https://archive.apache.org/dist/maven/maven-3/) 下载 binary ZIP，按下表解压。原终端没有全局 mvn。可用下面的项目脚本设置 MAVEN_HOME 和 Path，或将选定版本根目录的 `bin` 加入当前会话。
4. 验证 `java -version`、`javac -version`、`mvn.cmd -v`，对照 Maven 输出里的 Java home。IDEA 中分别选择 Project SDK 与 Maven home。Maven 用户配置在 `%USERPROFILE%\.m2\settings.xml`，私服凭据留在本机。

| 版本 | 根目录 |
|---|---|
| JDK 8u411，默认 | `D:\software\languageenv\java\jdk8` |
| JDK 11.0.27 | `D:\software\languageenv\java\jdk11` |
| JDK 17.0.15 | `D:\software\languageenv\java\jdk17` |
| Maven 3.5.3 | `D:\software\tool\maven\apache-maven-3.5.3-bin\apache-maven-3.5.3` |
| Maven 3.9.8 | `D:\software\tool\maven\apache-maven-3.9.8-bin\apache-maven-3.9.8` |

### Python、Conda、pip 与 uv

从 [Miniconda 归档](https://repo.anaconda.com/miniconda/) 选择 Windows x86_64 安装器。本机为 py312、Conda 24.4.0，安装在 `D:\software\virtual\miniconda`。在 Miniconda Prompt 中运行 `conda init powershell`，重开 PowerShell。检查 `conda info --envs`、`python -V`、`python -m pip --version`。base 使用 Python 3.12.3、pip 24.0。

以下命令仅用于创建缺失的环境。**只会恢复解释器版本**。已有环境可先用 `conda env export -n Orbitask --no-builds` 导出到受保护位置，检查渠道地址和本机 prefix，再用 `conda env create -f environment.yml` 恢复，或按各项目锁文件安装依赖。

```powershell
conda create -n Orbitask python=3.11.15
conda create -n aether_expand python=3.12.5
conda create -n d2l python=3.9.19
conda create -n hands-on-data-analysis python=3.9.21
conda create -n stable_diffusion_webui python=3.10.6
conda activate Orbitask
python -c "import sys; print(sys.executable)"
conda deactivate
```

uv 0.12.19 可从 [Astral 官方发布页](https://github.com/astral-sh/uv/releases) 获取 Windows x86_64 压缩包。将 uv.exe 和 uvx.exe 放入 `D:\software\tool\uv\bin`，添加该目录到 Path。设置用户变量 `UV_CACHE_DIR=D:\software\tool\uv\cache`。执行 `uv --version` 和 `uv cache dir`。带 uv.lock 的项目可在项目目录用 `uv sync --locked`。

### Node.js 和 npm

安装 [NVM for Windows](https://github.com/coreybutler/nvm-windows/releases)，管理目录 `NVM_HOME=D:\software\tool\nvm_win\nvm`，链接 `NVM_SYMLINK=D:\software\tool\nvm_node`。让安装器管理链接，不要预建同名实体目录。Path 各保留一个对应条目。若创建链接需要权限，使用管理员 PowerShell。

```powershell
nvm install 18.20.8
nvm install 20.18.0
nvm install 24.24.0
nvm use 20.18.0
nvm list
node -v
npm.cmd -v
```

默认 Node 20.18.0、npm 10.8.2。`nvm use` 会调整共享链接。只想临时切换可用文末脚本。本机 pnpm 仅命中 Codex 附带路径，不依赖它复建其他终端。

### .NET、IDE 和 Android

| 本机环境 | 安装与配置 | 验证 |
|---|---|---|
| .NET Runtime 6.0.16、6.0.36、8.0.21，Desktop Runtime 6.0.36 | 按应用依赖从 [Microsoft .NET](https://dotnet.microsoft.com/download/dotnet) 选 Windows x64 运行时。桌面应用选 Desktop Runtime。默认目录 `C:\Program Files\dotnet`。本机未列出 SDK，编译项目时另选相应 SDK | `dotnet --list-runtimes`、`dotnet --list-sdks` |
| VS Code 1.151.1 | 使用 [Windows 安装器](https://code.visualstudio.com/download)，启用 Add to PATH。本机命令目录 `D:\software\ide\microsoft\vscode\Microsoft VS Code\bin`。按项目选择 Python 解释器、Go SDK 或 WSL 扩展 | `code --version` |
| JetBrains Toolbox 3.8.1.0，CLion 2022.1.3、DataGrip 2022.1.5、GoLand / IDEA / WebStorm 2022.1.4、PyCharm 2022.1.4 和 2026.2.3 | 从 [Toolbox](https://www.jetbrains.com/toolbox-app/) 或各产品历史下载页安装到 `D:\software\ide\jetbrains` 下。CLion 和 IDEA 见前文。GoLand 指向 go1273，PyCharm 选对应环境 python.exe，WebStorm 选对应 node.exe，DataGrip 新建 MySQL 数据源指向 127.0.0.1:3306 | Help → About，分别运行项目或 Test Connection |
| Android Studio 2024.2、Android SDK API 34 | 从 [Android Studio](https://developer.android.com/studio) 安装到 `D:\software\ide\google\android_studio` 下。SDK Manager 将根目录设为 `D:\software\ide\google\android_sdk`，安装 Android 14 / API 34、Platform-Tools、项目需要的 Build-Tools。若 CLI 需要，设置 ANDROID_HOME 并加入 `%ANDROID_HOME%\platform-tools` | SDK Manager 检查 android-34，运行 `adb version` |

### NVIDIA、CUDA 与 cuDNN

1. RTX 4070 Ti SUPER 16 GB，采集驱动 591.59。先装 [NVIDIA Windows 驱动](https://www.nvidia.com/Download/index.aspx)，重启后运行 `nvidia-smi`。该命令显示的 CUDA 支持上限与已安装 Toolkit 版本分开看。
2. 本机 CUDA Toolkit 12.1.105。从 [CUDA 归档](https://developer.nvidia.com/cuda-toolkit-archive) 获取 12.1 Windows x64 安装器，自定义安装位置为 `D:\software\tool\cuda\v12.1`，保留兼容的新驱动。设置 CUDA_PATH 指向该根目录，Path 加 `%CUDA_PATH%\bin`，运行 `nvcc --version`。
3. 本机 cuDNN 9.2.1.18 对应 CUDA 12。按 [cuDNN Windows 指南](https://docs.nvidia.com/deeplearning/cudnn/installation/latest/windows.html) 将归档的 bin、include、lib 放在 `D:\software\tool\cudnn\v9.2.1` 下。Path 加其 bin，原生项目按需指定头文件和库目录。用 `where.exe cudnn*.dll` 检查搜索路径。框架可能自带库，需在相应环境验证实际 GPU 使用情况。

## WSL

### 安装 Debian 及配置 systemd

本机 WSL 3.0.5.0，仅有 Debian，运行模式 WSL 2，内核 6.18.58.1-microsoft-standard-WSL2。Debian 13.5 trixie amd64。虚拟盘为 `D:\ai\sublinux\debian\ext4.vhdx`。未发现 `%USERPROFILE%\.wslconfig`，观察到 28 个逻辑处理器、约 31 GiB RAM、8 GiB swap。这些是当前可见资源，无需人为固定上限。

全新 Windows 先启用固件虚拟化。参考 [Microsoft 安装说明](https://learn.microsoft.com/en-us/windows/wsl/install) 与 [WSL 命令](https://learn.microsoft.com/en-us/windows/wsl/basic-commands)，管理员 PowerShell 执行：

```powershell
wsl --install --no-distribution
# 按提示重启 Windows 后继续
wsl --update
wsl --set-default-version 2
wsl --list --online
wsl --help
```

本机已有 Debian 时跳过安装。新机若帮助列出 `--location` 且目标目录未使用，可执行 `wsl --install -d Debian --location D:\ai\sublinux\debian`。否则用 `wsl --install -d Debian` 接受默认位置。首次打开 Debian 创建普通用户 loevc 并自行设置密码。用 `wsl -l -v` 检查版本，进入后运行 `cat /etc/os-release` 确认发行版。在线安装得到的具体小版本可能不同。

本机默认用户 loevc 使用 Bash，属于 sudo 组。Windows 可用 `wsl -d Debian -u root` 进入维护终端。若新环境缺 sudo，可在 root 终端运行 `apt-get update && apt-get install -y sudo` 和 `usermod -aG sudo loevc`，重新登录。下文 Linux 命令按普通用户加 sudo 编写。

依照 [WSL systemd 指南](https://learn.microsoft.com/en-us/windows/wsl/systemd)，先确认装有 systemd 和 systemd-sysv，缺少时运行 `sudo apt-get install systemd systemd-sysv`。用 `sudoedit /etc/wsl.conf` 合并本机配置，保留其他已有节。

```ini
[boot]
systemd=true
```

仅在修改后且已安排停机时，从 PowerShell 执行 `wsl --terminate Debian`，再执行 `wsl -d Debian`。这会中断该发行版内的服务。用 `ps -p 1 -o comm=` 和 `systemctl --failed` 验证。

### Debian 基础环境

本机 APT 主源文件为 `/etc/apt/sources.list.d/0000debian.sources`，套件包括 trixie、trixie-updates、trixie-backports、trixie-security。新装保留发行版官方源，先检查 `apt-cache policy`。

```bash
sudo apt-get update
sudo apt-get install -y bash git openssh-client ca-certificates curl wget gnupg cron
sudo systemctl enable --now cron
git --version
ssh -V
curl --version
wget --version
gpg --version
systemctl is-active cron
```

- Bash 5.2.37、systemd 257.13、sudo 1.9.16p2、cron 3.0pl1。交互配置放在 `~/.bashrc`，用 `crontab -l` 查看当前用户任务。WSL 停止期间 cron 不运行。
- Git 2.47.3、OpenSSH 客户端 10.0p1。Linux 的 Git 身份与 Windows 分开配置。现有项目使用 HTTPS，按需配置凭据管理，避免将凭据放进远端 URL。这里未要求安装 SSH 服务端。
- curl 8.14.1、wget 1.25.0、GnuPG 2.4.7 和 ca-certificates 供 HTTPS 下载及软件源验签使用。
- 普通用户 PATH 未找到 Linux 原生 Python 3、Go、Java、Node、GCC、Make、CMake、Rust 和 nvcc。npm 来自挂载的 Windows 路径。按本机布局无需再安装这些工具。用 `type -a npm node python3 go java gcc` 区分来源。

## Docker

### 本机实测配置

Docker Engine 直接运行在 Debian 内，由 systemd 启动。当前上下文 default，使用 root 管理的守护进程。loevc 直接访问套接字被拒，使用 `sudo docker`。已装 rootless-extras 包，当前服务仍按系统级模式运行。

| 项目 | 值 |
|---|---|
| Engine / CLI | 29.6.1，docker-ce、docker-ce-cli、docker-ce-rootless-extras |
| containerd.io / Buildx / Compose | 2.2.6 / 0.35.0 / 5.3.1，后两项为 CLI 插件，命令是 `docker compose` |
| systemd | docker、containerd 已启用。Docker 单元在 `/usr/lib/systemd/system/docker.service` |
| 存储 | overlayfs，`io.containerd.snapshotter.v1`。Docker 根目录 `/var/lib/docker`，镜像及快照还使用 `/var/lib/containerd` |
| 运行时 | runc 为默认，另有 io.containerd.runc.v2、nvidia。cgroup v2，驱动 systemd，日志 json-file |
| GPU | nvidia-container-toolkit、toolkit-base、libnvidia-container-tools、libnvidia-container1 均为 1.19.1-1 |
| 网络 | 内置 bridge、host、none，外部 ai-network 为本地 bridge，未启用 IPv6。OCR 使用 nerine-document-ocr_default |

**跨版本软件源。** 现机的 `/etc/apt/sources.list.d/docker.list` 使用 `https://download.docker.com/linux/debian bookworm stable`，签名文件 `/etc/apt/keyrings/docker.gpg`，已安装 Docker 包带 debian.12 后缀。系统本身是 Debian 13。此处保留现状记录。全新 Debian 13 使用 trixie。现机不要再叠加第二个源。如需迁移，先核对 `apt-cache policy docker-ce containerd.io`、备份业务数据、安排服务窗口并模拟升级。

### 全新 Debian 上安装 Engine 和插件

按照 [Docker 官方 Debian 安装说明](https://docs.docker.com/engine/install/debian/) 操作。先检查 `dpkg -l docker.io docker-compose containerd runc` 和已有 Docker 源，若已有其他运行时或业务容器，先规划迁移。以下仅面向无既有 Docker 安装的新机。

```bash
sudo apt-get update
sudo apt-get install -y ca-certificates curl gnupg
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
. /etc/os-release
sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<EOF
Types: deb
URIs: https://download.docker.com/linux/debian
Suites: $VERSION_CODENAME
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
EOF
sudo apt-get update
apt-cache policy docker-ce docker-ce-cli containerd.io
sudo apt-get install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
sudo systemctl enable --now containerd docker
sudo docker version
sudo docker compose version
sudo docker buildx version
sudo docker info --format '{{.Driver}} {{.DockerRootDir}} {{.DefaultRuntime}}'
```

上面安装当前源的候选版本。需固定版本时先用 `apt-cache madison docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin` 查询当前发行版可用版本，再用完整的 `包名=版本` 安装。不要只备份 Docker 根目录，参见 [containerd 镜像存储](https://docs.docker.com/engine/storage/containerd/)。

### Docker 拉取代理

本机 `/etc/systemd/system/docker.service.d/http-proxy.conf` 设置 HTTP_PROXY、HTTPS_PROXY 和 NO_PROXY。前两者使用 HTTP 代理的 7890 端口，主机地址与 vLLM Compose 内的代理不同。代理用于守护进程拉镜像，容器内的下载另行配置。无需代理的网络可跳过本节。

按 [Docker 代理文档](https://docs.docker.com/engine/daemon/proxy/) 运行 `sudo mkdir -p /etc/systemd/system/docker.service.d`，再用 `sudoedit /etc/systemd/system/docker.service.d/http-proxy.conf` 编辑。下例把 PROXY_HOST 换成从 Debian 可访问的实际地址，排除项按网络调整。

```ini
[Service]
Environment="HTTP_PROXY=http://PROXY_HOST:7890"
Environment="HTTPS_PROXY=http://PROXY_HOST:7890"
Environment="NO_PROXY=localhost,127.0.0.1,::1"
```

执行 `sudo systemctl daemon-reload`。可与下一节合并为一次重启。若跳过 GPU 配置，在维护窗口执行 `sudo systemctl restart docker`。验证 `systemctl show docker -p DropInPaths`，有网络时用 `sudo docker run --rm hello-world` 验证基础运行。已有本地镜像时该命令不一定测试拉取。

### NVIDIA 容器运行时

先在 Debian 执行 `nvidia-smi`。找不到时检查 `/usr/lib/wsl/lib/nvidia-smi`、WSL 版本和 Windows 驱动。按 [NVIDIA WSL 指南](https://docs.nvidia.com/cuda/wsl-user-guide/index.html) 使用宿主驱动，避免在 WSL 内另装 Linux 显卡驱动。

新机按 [NVIDIA Container Toolkit 安装指南](https://docs.nvidia.com/datacenter/cloud-native/container-toolkit/latest/install-guide.html) 添加独立签名源。配置前备份已有 daemon.json。最后一步重启会影响运行中的容器。

```bash
set -o pipefail
key=/usr/share/keyrings/nvidia-container-toolkit-keyring.gpg
curl -fsSL https://nvidia.github.io/libnvidia-container/gpgkey | sudo gpg --dearmor -o "$key"
curl -fsSL https://nvidia.github.io/libnvidia-container/stable/deb/nvidia-container-toolkit.list |
  sed "s#^deb https://#deb [signed-by=$key] https://#" |
  sudo tee /etc/apt/sources.list.d/nvidia-container-toolkit.list >/dev/null
sudo apt-get update
sudo apt-get install -y nvidia-container-toolkit
sudo nvidia-ctk runtime configure --runtime=docker
sudo dockerd --validate --config-file=/etc/docker/daemon.json
sudo systemctl restart docker
sudo docker info --format '{{.DefaultRuntime}} {{json .Runtimes}}'
sudo docker run --rm --gpus all nvidia/cuda:12.4.1-base-ubuntu22.04 nvidia-smi
```

本机 `/etc/docker/daemon.json` 仅含以下设置。供比对，不要覆盖其他机器的已有配置。GPU 测试使用本机已有 CUDA 镜像标签，Windows 的 nvcc 版本独立。

```json
{
  "runtimes": {
    "nvidia": {
      "args": [],
      "path": "nvidia-container-runtime"
    }
  }
}
```

## 应用容器

以下命令用于**新环境、无同名容器、空数据目录**。已有机器先执行 `sudo docker ps -a`。本机另有 10 个已停止的 Nerine MySQL 测试容器和一个 hello-world 测试容器，无需作为基础服务复建。复建容器不会恢复历史数据。必须另外恢复数据库备份、模型、上传文件和密钥。

### MySQL 与 Redis

两者都在默认 bridge 上。本机 mysql8 用 mysql:8.0.46，重启策略 always，WSL 全接口发布 3306。redis 用 redis:7.4，启用 AOF，重启策略 unless-stopped，仅回环 6379。本机 Windows 侧观测到 wslrelay 回环转发。新机示例将 MySQL 也限制为本机访问，避免无意开放到其他接口。

```bash
sudo mkdir -p /root/data/mysql8 /root/data/redis
sudo install -d -m 0700 /root/virelia-secrets
sudoedit /root/virelia-secrets/mysql.env
```

在新建的 mysql.env 里只写一行 `MYSQL_ROOT_PASSWORD=自行生成的随机密码`，替换示例值。文件放在仓库外。初始化变量只对全新数据目录生效，已有数据库不要通过改环境变量重置密码。

```bash
sudo chmod 600 /root/virelia-secrets/mysql.env
sudo docker run -d --name mysql8 --restart always \
  --env-file /root/virelia-secrets/mysql.env -p 127.0.0.1:3306:3306 \
  -v /root/data/mysql8:/var/lib/mysql mysql:8.0.46
sudo docker run -d --name redis --restart unless-stopped \
  -p 127.0.0.1:6379:6379 -v /root/data/redis:/data \
  redis:7.4 redis-server --appendonly yes
sudo docker exec -it mysql8 mysqladmin -uroot -p ping
sudo docker exec redis redis-cli ping
```

MySQL 初始化完成后应返回 mysqld is alive，Redis 应返回 PONG。应用连接使用独立数据库账号，密码避免放在命令行或 Git 中。

### Nerine OCR

来自另一个仓库，需先具备 Nerine 源码、对应 Dockerfile 和所需的本地 bin-data。容器内读取 `/bin-overrides/local.csv`，绑定 `./bin-data:/bin-overrides:ro`。模型卷 `nerine-document-ocr_models` 挂载到 `/home/ocr/.paddlex`。重启策略 unless-stopped。

```bash
cd /mnt/d/resources/code/github/loevc/Nerine/services/document-ocr
sudo docker compose -p nerine-document-ocr -f compose.yaml config --quiet
sudo docker compose -p nerine-document-ocr -f compose.yaml up -d --build ocr
curl -fsS http://127.0.0.1:8099/health
```

### Virelia 的三个 AI 服务

本机 Ollama 和 Open WebUI 已按下表挂载重建，均为 created、unless-stopped。vLLM 已有镜像，未创建容器。三者使用同一个外部 ai-network。在 Debian 中执行 Compose。默认数据根目录为 `/srv/virelia/data`，可用 `VIRELIA_DATA_DIR` 指定其他 Linux 绝对路径。绑定设置 `create_host_path: false`，需要事先准备目录。

| 配置文件 | 镜像与端口 | 挂载和关键参数 |
|---|---|---|
| [Ollama](../docker/ollama/compose.yml) | ollama/ollama:latest，11434 → 11434 | `/srv/virelia/data/ollama:/root/.ollama`，申请所有 GPU，已迁移 qwen3:14b |
| [Open WebUI](../docker/open-webui/compose.yml) | ghcr.io/open-webui/open-webui:main，3000 → 8080 | `/srv/virelia/data/open-webui:/app/backend/data`，OLLAMA_BASE_URL 为 `http://ollama:11434`，WEBUI_NAME 为 Virelia AI |
| [vLLM](../docker/vllm/docker-compose.yml) | vllm/vllm-openai:v0.26.0，8000 → 8000 | `/srv/virelia/data/vllm:/root/.cache/huggingface`，GPU 0，host IPC，Qwen/Qwen3-14B-AWQ，最大长度 20480，并发序列 4 |

新机先在 Windows 检出项目。仓库的 `data/` 只有目录占位，不能用它恢复模型、密钥或数据库。已有数据应从独立备份恢复到 Debian 的 `/srv/virelia/data/`。以下仅用于全新环境，若目标路径已存在，请先检查 `ls -ld ~/workspace/Virelia`，不要覆盖真实目录。执行前确认用户、盘符和路径与本机一致。

```bash
mkdir -p ~/workspace
test -d /mnt/d/resources/code/github/loevc/Virelia/.git && ln -sT /mnt/d/resources/code/github/loevc/Virelia ~/workspace/Virelia
sudo install -d -m 0750 -o root -g loevc /srv/virelia
sudo install -d -m 0750 -o loevc -g loevc /srv/virelia/{data,logs,cache}
sudo install -d -m 0700 /srv/virelia/{secrets,migration}
mkdir -p /srv/virelia/data/{ollama,open-webui,vllm}
```

若有备份，先恢复运行数据及权限。启动前检查对外发布的端口和 vLLM 下载代理。仅本机使用时可把发布端口改成 `127.0.0.1:主机端口:容器端口`。latest 和 main 标签会变化。现机不需要重新拉取模型，直接启动已创建容器即可，见[运行维护](runbooks/local-maintenance.md)。以下是新机部署示例。

```bash
cd ~/workspace/Virelia
sudo docker network inspect ai-network >/dev/null 2>&1 || sudo docker network create --driver bridge ai-network
sudo docker compose -f docker/ollama/compose.yml up -d
sudo docker exec ollama ollama pull qwen3:14b
sudo docker compose -f docker/open-webui/compose.yml up -d
curl -fsS http://127.0.0.1:11434/api/tags
curl -fsS http://127.0.0.1:3000/health
```

vLLM 可单独部署。16 GB 显存下先确认 GPU 可用余量，避免同时加载两个大模型。配置语法通过不保证显存够用。需要鉴权时检查实际服务的环境变量传递方式，Compose 的 .env 文件不会自动将全部变量注入容器。

```bash
cd ~/workspace/Virelia
sudo docker compose -f docker/vllm/docker-compose.yml config --quiet
sudo docker compose -f docker/vllm/docker-compose.yml up -d
sudo docker compose -f docker/vllm/docker-compose.yml ps
curl -fsS http://127.0.0.1:8000/v1/models
```

## 验收和排查

在可信的 Windows Virelia 仓库根目录打开 PowerShell。第一条脚本依赖上文所列具体目录版本，仅改变当前会话的 PATH、JAVA_HOME 和 MAVEN_HOME。它选择 Python 解释器，未执行 Conda 激活钩子。第二条检查 Windows Git 状态及 WSL 软链接目标，调用 Debian root 执行仓库内的只读巡检。两条命令也可独立执行。

```powershell
.\scripts\Use-DevEnv.ps1 -Jdk 17 -Maven 3.9.8 -Node 24.24.0 -CondaEnv Orbitask
.\scripts\Test-Environment.ps1
```

| 现象 | 优先检查 |
|---|---|
| 工具版本不符 | PowerShell 的 `Get-Command -All` 与 IDE 的 SDK 路径，Linux 的 `type -a` |
| systemctl 无法连接 | PID 1、`/etc/wsl.conf`、是否重新启动过对应发行版 |
| Docker permission denied | 先用 `sudo docker version` 验证，保留原套接字权限 |
| 守护进程启动失败 | `sudo dockerd --validate --config-file=/etc/docker/daemon.json`、`sudo journalctl -u docker -n 50 --no-pager`，只在本机查看日志 |
| 拉不到镜像、模型 | 分别检查 Docker 守护进程、容器内代理和模型仓库权限 |
| WebUI 无模型 | 确认服务已启动、同属 ai-network、Ollama 标签列表与挂载目录正确 |
| 磁盘不足 | `df -h / /mnt/d`、`sudo docker system df` 和 Windows D 盘余量共同判断 |

另见[环境盘点](local-environment.md)与[维护记录](runbooks/local-maintenance.md)。本手册不保存密码，不自动安装、重启或清理任何服务。
