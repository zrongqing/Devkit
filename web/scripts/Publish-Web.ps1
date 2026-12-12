[CmdletBinding()]
param(
    [string]$SshTarget,
    [uri]$SiteUrl,
    [string]$RemoteRoot
)

$ErrorActionPreference = 'Stop'
$webRoot = Split-Path -Parent $PSScriptRoot

if (-not $SshTarget -or -not $SiteUrl) {
    $configPath = Join-Path $webRoot '.vscode/devkit-deploy.local.json'
    if (-not (Test-Path -LiteralPath $configPath -PathType Leaf)) {
        throw 'Set SshTarget and SiteUrl in .vscode/devkit-deploy.local.json or pass both on the command line.'
    }
    $config = Get-Content -Raw -LiteralPath $configPath | ConvertFrom-Json
    if (-not $SshTarget) { $SshTarget = $config.SshTarget }
    if (-not $SiteUrl) { $SiteUrl = $config.SiteUrl }
    if (-not $RemoteRoot) { $RemoteRoot = $config.RemoteRoot }
}

if (-not $RemoteRoot) { $RemoteRoot = '/var/www/devkit' }

if ($SshTarget -notmatch '\A(?:[A-Za-z0-9_][A-Za-z0-9_.-]*@)?[A-Za-z0-9_][A-Za-z0-9_.-]*\z') {
    throw 'SshTarget must be an SSH alias or user@host.'
}

if (-not $SiteUrl -or -not $SiteUrl.IsAbsoluteUri -or $SiteUrl.Scheme -notin @('http', 'https') -or
    $SiteUrl.AbsolutePath -ne '/' -or $SiteUrl.Query -or $SiteUrl.Fragment -or $SiteUrl.UserInfo) {
    throw 'SiteUrl must be an HTTP or HTTPS site root, e.g. https://devkit.example.com/.'
}

if ($RemoteRoot -notmatch '\A(?:/[A-Za-z0-9._-]+)+\z' -or $RemoteRoot -match '/\.{1,2}(?:/|$)') {
    throw 'RemoteRoot must be an absolute Linux directory without dot segments, e.g. /var/www/devkit.'
}

function Invoke-CheckedCommand {
    param([string]$Program, [string[]]$Arguments)

    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) {
        throw "$Program failed with exit code $LASTEXITCODE."
    }
}

$dist = Join-Path $webRoot 'dist'
$releaseId = [Guid]::NewGuid().ToString('N')
$archiveName = ".devkit-web-$releaseId.tar.gz"
$scratch = Join-Path ([System.IO.Path]::GetTempPath()) "devkit-web-$releaseId"
$sshOptions = @('-o', 'BatchMode=yes', '-o', 'ConnectTimeout=10')

foreach ($program in @('npm.cmd', 'ssh.exe', 'scp.exe', 'tar.exe', 'curl.exe')) {
    Get-Command $program -CommandType Application | Out-Null
}

$preflight = "test -w '$RemoteRoot' || { echo 'The SSH account needs write access to $RemoteRoot.' >&2; exit 1; }; command -v tar >/dev/null && command -v flock >/dev/null"
Invoke-CheckedCommand 'ssh.exe' ($sshOptions + @($SshTarget, $preflight))

New-Item -ItemType Directory -Path $scratch | Out-Null
Push-Location $webRoot
try {
    Write-Host 'Building Devkit Web...'
    Invoke-CheckedCommand 'npm.cmd' @('ci')
    Invoke-CheckedCommand 'npm.cmd' @('run', 'build')
    $expectedIndex = (Get-FileHash -LiteralPath (Join-Path $dist 'index.html')).Hash

    Write-Host "Uploading release $releaseId..."
    $archive = Join-Path $scratch $archiveName
    Invoke-CheckedCommand 'tar.exe' @('-czf', $archive, '-C', $dist, '.')
    Invoke-CheckedCommand 'scp.exe' ($sshOptions + @($archive, "${SshTarget}:$archiveName"))

    $activate = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'Activate-WebRelease.sh')
    $activate | ssh.exe @sshOptions $SshTarget "tr -d '\r' | bash -s -- '$releaseId' '$RemoteRoot'"
    if ($LASTEXITCODE -ne 0) {
        throw 'The server failed to activate the release.'
    }

    Write-Host 'Checking the public site...'
    $servedIndex = Join-Path $scratch 'served-index.html'
    $checkUrl = "$($SiteUrl.AbsoluteUri)?devkit-release=$releaseId"
    Invoke-CheckedCommand 'curl.exe' @('--fail', '--silent', '--show-error', '--location', '--max-time', '20', '--output', $servedIndex, $checkUrl)
    if ((Get-FileHash -LiteralPath $servedIndex).Hash -ne $expectedIndex) {
        throw "Release $releaseId is active on the server, but $SiteUrl did not return its index.html. Check the Nginx site and any CDN cache."
    }

    Write-Host "Published and verified $releaseId at $SiteUrl"
}
finally {
    Pop-Location
    foreach ($file in @($archiveName, 'served-index.html')) {
        $path = Join-Path $scratch $file
        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
    }
    Remove-Item -LiteralPath $scratch -Force
}
