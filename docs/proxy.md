# Debian 统一代理

本机通过 Windows 的 HTTP 代理 `192.168.1.12:7890` 出站。HTTPS 使用同一 HTTP 代理建立 CONNECT 隧道。WSL 的 Bash、APT、Git、Docker Engine 和三个 Virelia AI 服务共用这个地址。Windows 系统代理、Windows Git、SSH、其他项目的容器环境均由各自管理。

## 日常操作

在 Windows 仓库根目录打开 PowerShell，或在 Debian 新开的 Bash 中使用 `vproxy`。下面每行是独立操作。

| 操作 | Windows PowerShell | Debian Bash |
|---|---|---|
| 检测 | `.\scripts\Proxy.ps1 check` | `vproxy check` |
| 开启 | `.\scripts\Proxy.ps1 enable` | `vproxy enable` |
| 关闭 | `.\scripts\Proxy.ps1 disable` | `vproxy disable` |
| 修改或恢复地址 | `.\scripts\Proxy.ps1 set 192.168.1.12:7890` | `vproxy set 192.168.1.12:7890` |

- **切换前先确认服务窗口。** 仅当 Docker 的实际代理不同，脚本才重启 Docker。本机未启用 live-restore，重启可能短暂中断 MySQL、Redis、OCR 等服务。已存在且代理发生变化的 AI 容器会按原镜像重建，原先运行的重新启动，未运行的保留未启动状态。未创建的服务不会自动部署。容器可写层中的临时改动可能丢失，运行数据仍使用 Linux 绑定目录。
- `set` 只接受 IPv4:端口，保持当前开关。修改地址或开启前，先经目标代理访问 `https://deb.debian.org/`。失败则不写配置。关闭无需网络，保留地址以便再次开启。旧终端不会自动更新，执行 `source /etc/profile.d/virelia-proxy.sh` 或重开终端。用 `vproxy` 切换会同时刷新发起操作的 Bash。
- `check` 检查落盘配置、loevc 和 root 新交互式 Bash、Git 对 GitHub 的有效 HTTP 代理、APT、Docker 运行时、Compose 解析值和已有容器环境。启用时额外做 HTTPS 转发测试，关闭时不发外网请求。非零退出表示有失败。检测不会启动 AI 服务或下载模型。
- `vproxy` 内部调用 sudo。Windows 入口以 Debian root 运行当前仓库脚本。仅从可信分支执行。不要把口令或令牌放进代理地址。

## vproxy 的来源与加载方式

`vproxy` 是 Virelia Proxy 的缩写。这个 Bash 函数由 Virelia 提供，随项目初始化安装，无需通过 APT 单独安装。初始化后，在 Debian 的交互式 Bash 中可以从任意目录调用。

1. **注册**。执行 `setup` 时，脚本将 [profile.sh](../scripts/proxy/profile.sh) 复制到 `/etc/profile.d/virelia-proxy.sh`，并在 `/etc/bash.bashrc` 加入加载语句。修改仓库中的函数定义后，需重新执行 `setup` 更新系统副本。
2. **调用**。输入 `vproxy check` 时，函数通过 `sudo bash` 调用 `/home/loevc/workspace/Virelia/scripts/proxy/manage.sh`，并原样传递参数。该路径通过 WSL 软链接指向 Windows 仓库的 [manage.sh](../scripts/proxy/manage.sh)。配置校验和生成由 [config.sh](../scripts/proxy/config.sh) 负责。
3. **刷新**。命令成功后，函数在当前 Bash 中加载 `/srv/virelia/configs/shell.sh`，使环境变量立即生效。其他已打开的终端需要分别刷新。

### 查看定义与排查命令找不到

```bash
type vproxy         # 查看 Bash 如何解析这个名称
type -t vproxy      # 正常输出 function
declare -f vproxy   # 查看完整函数定义
```

如果提示 `vproxy: command not found`，在当前 Debian Bash 中重新加载已安装的函数。

```bash
source /etc/profile.d/virelia-proxy.sh
type -t vproxy
vproxy check
```

如果加载文件不存在，按下一节执行初始化。直接使用 `vproxy` 即可，函数内部已调用 `sudo`。非交互脚本可直接运行 `sudo bash /home/loevc/workspace/Virelia/scripts/proxy/manage.sh check`，无需依赖 Bash 启动文件。

## 安装与配置位置

前置条件为 Debian、systemd、curl、Git、APT、Docker Engine、Compose 插件、flock，以及 [WSL 工作区软链接](environment-setup.md)。本机已完成初始化。新机从 Windows 仓库执行 `.\scripts\Proxy.ps1 setup`，或在 Debian 仓库执行 `sudo bash scripts/proxy/manage.sh setup`。必要时先调整[初始配置](../configs/proxy/proxy.env.example)。已存在的运行配置优先。若初始网络不使用代理，可将模板的 ENABLED 设为 0 再初始化。

唯一运行配置为 `/srv/virelia/configs/proxy.env`，由命令维护，内容示例如下。

```ini
ENABLED=1
ENDPOINT=192.168.1.12:7890
```

| 使用方 | 配置及作用范围 |
|---|---|
| Bash | `/etc/profile.d/virelia-proxy.sh` 和 `/etc/bash.bashrc` 加载 `/srv/virelia/configs/shell.sh`。首次安装清除 loevc 原有三条旧代理导出。直接用 wsl --exec 启动的进程不一定加载 Bash 配置 |
| APT | `/etc/apt/apt.conf.d/80proxy` 管理 HTTP 和 HTTPS。关闭后该文件为空 |
| Debian Git | `/etc/gitconfig` 引用 `/etc/virelia-git.conf`。http.proxy 用于 HTTP 和 HTTPS。用户和仓库配置可覆盖它。共享仓库的 .git/config 不写代理 |
| Docker Engine | `/etc/systemd/system/docker.service.d/http-proxy.conf` 管理镜像拉取代理。本机保留 localhost 和 127.0.0.1 直连 |
| Ollama、Open WebUI、vLLM | Compose 的可选 env_file 从 `/srv/virelia/configs/containers.env` 加载大小写代理变量。回环、ollama、open-webui、vllm、host.docker.internal 直连。独立的 vLLM 令牌设置保留 |

## 维护与异常处理

首次安装前的相关文件备份位于 `/srv/virelia/migration/proxy-original/`，仅 root 可访问，按原路径保存。关闭代理会停用统一设置，原有失效地址不会恢复。历史迁移备份不参与加载。

1. 转发失败时检查 Windows 当前 WLAN 地址、代理程序监听端口和局域网访问设置。地址变化后执行 set。HTTPS 检测同时依赖 Debian 镜像站可达。
2. 局部配置漂移时核对报错的文件。修正冲突后用 setup 重新应用。配置文件逐个替换，服务重建失败时可能出现部分已更新的状态。处理后再执行 check。
3. 容器名、挂载目录或镜像与当前项目不一致时，脚本拒绝直接替换该容器。先核对部署来源。重建既有 Open WebUI 时会在内存中转交当前镜像可写层新增的 .webui_secret_key，其他容器内临时文件需自行管理。
4. 在 Debian 仓库中运行 `bash tests/proxy.sh` 可隔离测试配置生成、地址校验和关闭行为，不改系统配置。
