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

## 双端巡检

`Test-Environment.ps1` 检查磁盘、工具路径、两个仓库的 Git 状态，并调用 Debian 下的 `scripts/setup.sh`。后者只查询资源、systemd、Docker、外部网络 ai-network、三份 Compose、运行中服务和绑定目录。WSL Git 使用 loevc，Docker 查询使用 root。运行前应确认当前工作区脚本可信。按需执行，未注册计划任务。

- Windows 是代码主目录。WSL 旧工作区 `/home/loevc/workspace/Virelia` 保留。Git 状态基于各自本地跟踪引用，巡检不访问远端。仓库本地设置 core.autocrlf=true，Shell 脚本由 .gitattributes 强制 LF。
- Windows 经 SHA-256 核对的 18 个本地文件是迁移时的副本。两个已停止容器仍使用 WSL 的 `data/ollama` 和 `data/open-webui`。巡检只比较 Compose 文本，不比较模型和数据库。
- 需要沿用原数据时，使用既有容器。直接从 Windows 副本执行 Compose up 可能改变绑定路径。Open WebUI 旧容器可写层含 `/app/backend/.webui_secret_key`，未复制该密钥，重建前应单独保护。vLLM 仅有镜像。Compose 验证不启动模型。
- 保留 WSL 默认资源和 systemd，未修改 Docker 权限。MySQL 3306、Redis 6379、Nerine OCR 8099 仍使用原配置。WSL 内 MySQL 绑定所有接口，Windows 侧采样仅看到回环转发。

## 磁盘分析

执行 `.\scripts\Test-Environment.ps1 -MeasureCaches` 可额外汇总下面七个目录。迁移后 C 盘剩余约 39.74 GiB，D 盘约 134.83 GiB。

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

硬链接和共享依赖会影响实际占用。Maven 本地仓库还可能包含未发布的包。Docker 另报镜像可回收约 30.99 GB、构建缓存约 514 MB，其中大型 vLLM 镜像仍供本地使用。WSL 虚拟盘位于 D 盘。上述数字不能直接作为 Windows 可释放容量。本轮只分析占用，保留所有缓存、卷、镜像和旧数据。
