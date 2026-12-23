param([switch]$MeasureCaches)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Get-PSDrive C,D | Select-Object Name,@{n='FreeGiB';e={[math]::Round($_.Free/1GB,2)}} | Format-Table
foreach ($tool in 'git','go','java','mvn.cmd','python','node','gcc','nvcc') {
    $command = Get-Command $tool -ErrorAction SilentlyContinue
    if ($command) { "$tool -> $($command.Source)" } else { Write-Warning "$tool missing from PATH" }
}
git --no-optional-locks -C $root status -sb
if ($LASTEXITCODE) { throw 'Cannot inspect Windows repository' }
if ($MeasureCaches) {
    $paths = @(
        (go env GOCACHE)
        (python -m pip cache dir)
        (uv cache dir)
        "$env:LOCALAPPDATA\npm-cache"
        "$HOME\.m2\repository"
        "$HOME\.gradle\caches"
        'D:\software\virtual\miniconda\pkgs'
    )
    foreach ($path in $paths) {
        if ($path -and (Test-Path -LiteralPath $path -PathType Container)) {
            $size = Get-ChildItem -LiteralPath $path -File -Force -Recurse | Measure-Object Length -Sum
            '{0:N2} GiB  {1}' -f ($size.Sum/1GB),$path
        }
    }
}
$link = '/home/loevc/workspace/Virelia'
wsl.exe -d Debian -u loevc --cd $root --exec test -L $link
if ($LASTEXITCODE) { throw "Expected WSL symlink at $link" }
wsl.exe -d Debian -u loevc --cd $root --exec test $link -ef .
if ($LASTEXITCODE) { throw 'WSL link does not resolve to the Windows project' }
"WSL link OK: $link -> $root"
wsl.exe -d Debian -u root --cd $root --exec bash scripts/setup.sh
if ($LASTEXITCODE) { throw 'Debian checks failed' }
