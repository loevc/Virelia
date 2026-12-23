param(
    [Parameter(Position=0)]
    [ValidateSet('setup','enable','disable','check','set')]
    [string]$Action = 'check',
    [Parameter(Position=1)][string]$Endpoint
)
$ErrorActionPreference = 'Stop'
if (($Action -eq 'set') -ne [bool]$Endpoint) { throw 'Use: .\scripts\Proxy.ps1 set IPv4:port' }
$arguments = @('scripts/proxy/manage.sh', $Action.ToLowerInvariant())
if ($Endpoint) { $arguments += $Endpoint }
wsl.exe -d Debian -u root --cd (Split-Path -Parent $PSScriptRoot) --exec bash @arguments
if ($LASTEXITCODE) { throw "Proxy $Action failed (exit $LASTEXITCODE)" }
