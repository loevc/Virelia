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

[统一代理操作手册](docs/proxy.md) · 在 PowerShell 运行 `.\scripts\Proxy.ps1 check`，或在 Debian Bash 运行 `vproxy check`。支持 `enable`、`disable`、`set IPv4:端口`。切换 Docker 代理可能短暂中断运行中的服务。

## Roadmap

See docs/roadmap.md
