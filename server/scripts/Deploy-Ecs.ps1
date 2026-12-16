[CmdletBinding()]
param(
    [ValidatePattern('^[a-zA-Z0-9_][a-zA-Z0-9_.-]*\z')]
    [string]$SshTarget = 'devkit-ecs',
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9.-]*$')]
    [string]$SiteHost,
    [ValidatePattern('^[a-zA-Z0-9][a-zA-Z0-9_.-]*\z')]
    [string]$RollbackTo
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$sshOptions = @('-o', 'BatchMode=yes', '-o', 'StrictHostKeyChecking=yes', '-o', 'ConnectTimeout=10')

function Invoke-CheckedCommand([string]$Program, [string[]]$Arguments) {
    & $Program @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Program failed ($LASTEXITCODE)." }
}

function Invoke-EcsCommand([string]$Command) {
    Invoke-CheckedCommand ssh.exe ($sshOptions + @($SshTarget, $Command))
}

function Test-SiteResponse([string]$Path, [int]$Expected) {
    $status = Invoke-CheckedCommand curl.exe @('-q', '-sS', '--max-time', '12', '-o', 'NUL',
        '-w', '%{http_code}', "https://${SiteHost}:12500/api/v1/$Path")
    Write-Host "$Path HTTP $status"
    if ($status -ne "$Expected") { throw "Expected HTTP $Expected for $Path." }
}

if (!$SiteHost) {
    $config = Invoke-CheckedCommand ssh.exe @('-G', $SshTarget)
    $SiteHost = ($config | Where-Object { $_ -like 'hostname *' }) -replace '^hostname ', ''
}
if ($SiteHost -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]*\z') { throw 'Invalid HTTPS host.' }
$runId = (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + [guid]::NewGuid().ToString('N').Substring(0, 8)
$stage = "/opt/devkit/staging/$runId"
$unit = "devkit-deploy-$runId"
$work = Join-Path ([IO.Path]::GetTempPath()) $unit
Write-Host "Target $SshTarget / https://${SiteHost}:12500  Job $unit"
$current = Invoke-EcsCommand 'set -e; test "$(id -u)" = 0; cd /opt/devkit; test -L current; test -r /etc/devkit/api/database.json; readlink -e current'
if ($current -notmatch '^/opt/devkit/releases/[a-zA-Z0-9][a-zA-Z0-9_.-]*\z') { throw 'Unexpected current release.' }
Write-Host "Current $current"
if (!$RollbackTo) { Test-SiteResponse 'auth/me' 401 }

New-Item -ItemType Directory -Path $work | Out-Null
Push-Location $root
try {
    $script = Join-Path $work 'activate.sh'
    $source = Get-Content -LiteralPath "$PSScriptRoot/Activate-Ecs.sh" -Encoding UTF8 -Raw
    [IO.File]::WriteAllText($script, $source.Replace("`r`n", "`n"), [Text.UTF8Encoding]::new($false))
    $uploads = @($script, (Join-Path $PSScriptRoot 'PanelProjects.py'))
    $digest = 'rollback'
    $release = $RollbackTo
    if (!$RollbackTo) {
        $revision = Invoke-CheckedCommand git.exe @('rev-parse', '--short', 'HEAD')
        if ($revision -notmatch '^[0-9a-f]+\z') { throw 'Unexpected Git revision.' }
        $release = "$runId-$revision"
        $payload = Join-Path $work 'payload'
        foreach ($name in 'Application', 'FileStorage', 'Business') {
            $project = "src/$name/Devkit.$name.Api/Devkit.$name.Api.csproj"
            $output = Join-Path $payload $name
            Invoke-CheckedCommand dotnet.exe @('publish', $project, '-c', 'Release', '-r', 'linux-x64',
                '--self-contained', 'false', '-o', $output, '-p:DebugType=None', '-v:q')
            # The host requires this file and loads the real connection from /etc/devkit/api.
            [IO.File]::WriteAllText((Join-Path $output 'database.json'), '{}')
            Get-ChildItem -LiteralPath $output -Filter 'appsettings.*.json' -File | Remove-Item
        }
        $archive = Join-Path $work 'apis.tar.gz'
        Invoke-CheckedCommand tar.exe @('-czf', $archive, '-C', $payload, '.')
        $digest = (Get-FileHash -LiteralPath $archive).Hash.ToLowerInvariant()
        $uploads += $archive
    }

    Write-Host "Uploading $release ($digest)"
    Invoke-EcsCommand "mkdir -m 700 '$stage'"
    Invoke-CheckedCommand scp.exe ($sshOptions + $uploads + @("${SshTarget}:$stage/"))
    # Keep the panel's API processes alive after the deployment job exits.
    Invoke-EcsCommand "cd '$stage' && systemd-run --wait --collect -p KillMode=process --unit=$unit /bin/bash '$stage/activate.sh' '$current' '$release' '$digest' '$SiteHost'; rc=`$?; cat '$stage/result.log'; exit `$rc"
    Write-Host "Active release $release. Checking the public site..."
    Test-SiteResponse 'auth/me' 401
    if (!$RollbackTo) {
        foreach ($area in 'identity', 'storage', 'system') { Test-SiteResponse "$area/health/ready" 204 }
    }
    Write-Host "Verified $release. Previous $current"
} finally {
    Pop-Location
    Remove-Item -LiteralPath $work -Force -Recurse
}
