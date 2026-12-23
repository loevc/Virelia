param(
    [ValidateSet('8','11','17')][string]$Jdk = '8',
    [ValidateSet('3.5.3','3.9.8')][string]$Maven = '3.9.8',
    [ValidateSet('18.20.8','20.18.0','24.24.0')][string]$Node = '20.18.0',
    [string]$CondaEnv = 'base',
    [string]$Software = 'D:\software'
)
$ErrorActionPreference = 'Stop'
if ($CondaEnv -notmatch '^[a-zA-Z0-9_-]+$') { throw 'Invalid Conda environment name' }
$java = "$Software\languageenv\java\jdk$Jdk"
$mvn = "$Software\tool\maven\apache-maven-$Maven-bin\apache-maven-$Maven"
$python = "$Software\virtual\miniconda"
if ($CondaEnv -ne 'base') { $python += "\envs\$CondaEnv" }
$tools = @(
    "$java\bin\java.exe"
    "$mvn\bin\mvn.cmd"
    "$Software\tool\nvm_win\nvm\v$Node\node.exe"
    "$python\python.exe"
    "$Software\ide\jetbrains\clion\CLion 2022.1.3\bin\mingw\bin\gcc.exe"
)
foreach ($tool in $tools) {
    if (!(Test-Path -LiteralPath $tool -PathType Leaf)) { throw "Missing $tool" }
}
# Rebuild from the initial session to avoid leaking previous versions into PATH.
if (!$env:VIRELIA_INITIAL_PATH) { $env:VIRELIA_INITIAL_PATH = $env:Path }
$bins = @($tools | ForEach-Object { Split-Path -Parent $_ })
$bins += @("$python\Scripts", "$python\Library\bin")
$seen = @{}
$env:Path = (($bins + $env:VIRELIA_INITIAL_PATH.Split(';')) | Where-Object {
    $key = $_.TrimEnd('\')
    if ($key -and !$seen.ContainsKey($key)) { $seen[$key] = $true; $true }
}) -join ';'
$env:JAVA_HOME = $java
$env:MAVEN_HOME = $mvn
Get-Command java,mvn.cmd,node,python,gcc,go,git | Select-Object Name,Source
