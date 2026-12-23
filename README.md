# Virelia

A personal private AI development platform.

## Vision

Build a fully local AI platform.

## Features

- Local LLM
- AI Agents
- Knowledge Base
- Workflow Automation

## Local environment

Windows 维护唯一工作区。Debian 的 `~/workspace/Virelia` 是指向 Windows 仓库的软链接。Ollama、Open WebUI、vLLM 的运行数据位于 Debian 的 `/srv/virelia/data/`。请在 Debian 中执行 Docker Compose。

仓库内的 `data/` 仅保留目录占位。备份和恢复请使用 Debian 的 `/srv/virelia/data/`。

[Windows、WSL 与 Docker 安装配置](docs/environment-setup.md)

[本地开发环境、物理硬件与 WSL 服务盘点](docs/local-environment.md)

[Windows 工具切换、双端巡检与磁盘分析](docs/runbooks/local-maintenance.md)

```powershell
.\scripts\Use-DevEnv.ps1
.\scripts\Test-Environment.ps1
```

## Debian 代理

`vproxy`（Virelia Proxy）是本项目为 WSL Debian 定义的 Bash 函数。初始化后可在任意目录运行 `vproxy check`，用 `type vproxy` 查看定义。Windows PowerShell 入口为 `.\scripts\Proxy.ps1 check`。

开启、关闭、修改地址和排查命令加载问题见[统一代理操作手册](docs/proxy.md)。切换 Docker 代理可能短暂中断运行中的服务。

## Roadmap

See docs/roadmap.md
