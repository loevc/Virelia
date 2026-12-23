# Windows 与 WSL 日常维护

2026-12-23 整理结果。硬件和工具安装位置见[环境盘点](../local-environment.md)。在 Windows 仓库根目录的 PowerShell 执行以下命令。

## 初始化当前开发终端

```powershell
.\scripts\Use-DevEnv.ps1
.\scripts\Test-Environment.ps1
```

第一条命令先检查工具文件，再调整当前进程的 PATH、JAVA_HOME 和 MAVEN_HOME，输出工具路径。重复切换时按首次运行前的 PATH 重建并去重。关闭终端恢复原环境。保留系统及用户 PATH、NVM 全局链接和 IDE 设置。默认软件根目录为 `D:\software`，可通过 `-Software` 指定同结构目录。

| 已实测组合 | JDK | Maven | Node.js | Python |
|---|---|---|---|---|
| 默认 | 8u411 | 3.9.8 | 20.18.0 | base 3.12.3 |
| Orbitask | 17.0.15 | 3.9.8 | 24.24.0 | Orbitask 3.11.15 |
| d2l | 11.0.27 | 3.5.3 | 18.20.8 | d2l 3.9.19 |

```powershell
.\scripts\Use-DevEnv.ps1 -Jdk 17 -Node 24.24.0 -CondaEnv Orbitask
.\scripts\Use-DevEnv.ps1 -Jdk 11 -Maven 3.5.3 -Node 18.20.8 -CondaEnv d2l
```

脚本选择解释器及其 Scripts、Library\bin 路径，未执行 Conda 激活钩子。依赖钩子的项目应在独立 Conda 终端中运行。GCC 来自 CLion 的 MinGW 11.2.0。IDE 中的 SDK 和 Maven 版本可按项目独立选择。

## 单仓库与运行数据

2026-12-23 已完成切换。Windows 仓库为 `D:\resources\code\github\loevc\Virelia`。Debian 的 `/home/loevc/workspace/Virelia` 通过软链接指向 `/mnt/d/resources/code/github/loevc/Virelia`。两端共用 Git 索引，建议在 Windows 提交，避免同时写入。不要在软链接内递归清理文件，这会修改 Windows 项目。若旧终端仍停留在已删除的目录，执行 `cd ~ && cd ~/workspace/Virelia`。

| Debian 路径 | 内容和维护方式 |
|---|---|
| `/srv/virelia/data/ollama` | 映射到 `/root/.ollama`，含模型和 Ollama 身份文件 |
| `/srv/virelia/data/open-webui` | 映射到 `/app/backend/data`，含 SQLite、向量库及上传文件 |
| `/srv/virelia/data/vllm` | 映射到 `/root/.cache/huggingface`，vLLM 尚未创建容器 |
| `/srv/virelia/secrets/vllm.env` | 仅 root 可读写的迁移快照。Compose 仍按项目文件位置读取 `docker/vllm/.env`，二者不自动同步 |
| `/srv/virelia/migration/` | 仅 root 访问。旧仓库的 wsl.bundle、wsl-working.patch 和 wsl-git-config，供追溯。原代理配置不自动导入 Windows |
| `/srv/virelia/logs/`、`/srv/virelia/cache/` | 前者收存原 wsl.log，后者预留。Docker 自身日志和镜像仍由 Docker 管理 |

### Windows 重复数据清理

迁移时已验证 Linux 数据的属主和权限。清理前，Windows 与 Debian 的 20 个文件逐一比对路径、大小和 SHA-256，全部一致。按 Qwen3 14B 清单验证了 5 个模型文件，并在临时副本上对 webui.db 和 chroma.sqlite3 执行 SQLite integrity_check，均通过。

Windows 已移除 15 个重复文件，共 9,277,304,944 字节（约 8.64 GiB）。仓库 `data/` 只保留 minio、ollama、open-webui、postgres、redis、vector、vllm 七个一级目录和空的 .gitkeep。Git 忽略运行数据，仅允许一级目录下的占位文件。

**备份源为 Debian 的 `/srv/virelia/data/`。** Windows 项目及其 WSL 软链接均不含运行数据。备份前停止写入或使用数据库一致性备份，保留 Linux 属主和权限，并把备份另存到独立介质。

## 统一代理

在 Windows 仓库运行 `.\scripts\Proxy.ps1 check`，或在 Debian 交互式 Bash 运行 `vproxy check`。开启、关闭、修改地址及备份位置见[统一代理手册](../proxy.md)。切换守护进程代理会重启 Docker，先安排服务窗口。常规环境巡检不主动访问外网。

## 日常操作与巡检

Windows 运行 `Test-Environment.ps1` 检查仓库、工具和软链接目标，调用 Debian root 执行 `scripts/setup.sh`。该脚本检查 systemd、Docker、ai-network、Compose、数据目录及已有容器的读写挂载。只在可信工作区执行。巡检不启动应用。

两个容器重建后未启动。要沿用已创建的容器，在 Debian 执行以下命令。启动前检查端口暴露范围。

```bash
cd ~/workspace/Virelia
readlink -f .
sudo bash scripts/setup.sh
sudo docker start ollama
sudo docker start open-webui
```

Open WebUI 的容器内部密钥已在重建时转交，未在宿主机留存单独副本。日常可使用 start / stop。后续删除或强制重建容器时，该密钥可能重置。

三份 Compose 默认使用 `/srv/virelia/data`，关闭了自动创建宿主目录。覆盖示例为 `sudo env VIRELIA_DATA_DIR=/绝对路径 docker compose -f docker/ollama/compose.yml config --quiet`。覆盖时须先迁移数据，启动和巡检使用同一变量。变更挂载需要重建，单纯重启不会生效。新机步骤见[安装手册](../environment-setup.md)。

MySQL 3306、Redis 6379、Nerine OCR 8099 保留原配置。MySQL 和 Redis 仍挂载 `/root/data/mysql8`、`/root/data/redis`。Virelia 的 data/redis 仅是项目占位目录。

## 磁盘分析

执行 `.\scripts\Test-Environment.ps1 -MeasureCaches` 可额外汇总下面七个目录。首次复制到 Windows 时 C 盘剩余约 39.74 GiB，D 盘约 134.83 GiB。

| 目录 | 盘符 | 文件逻辑大小（GiB） |
|---|---|---:|
| Go 构建缓存 | C | 0.08 |
| pip 缓存 | C | 3.40 |
| npm 缓存 | C | 0.36 |
| Maven 本地仓库 | C | 1.61 |
| Gradle 缓存 | C | 4.25 |
| uv 缓存 | D | 4.92 |
| Miniconda pkgs | D | 4.77 |
| 合计 | | 19.39 |

硬链接和共享依赖会影响实际占用。Maven 本地仓库还可能包含未发布的包。Docker 另报镜像可回收约 30.99 GB、构建缓存约 514 MB，其中大型 vLLM 镜像仍供本地使用。WSL 虚拟盘位于 D 盘。上述数字不能直接作为 Windows 可释放容量。缓存盘点未删除缓存、卷或镜像。迁移时 VHDX 曾因临时双份数据扩展，删除旧文件不保证立即缩小 VHDX。
