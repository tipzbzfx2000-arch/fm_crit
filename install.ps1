# =====================================================================
#  FREE FOR YOU - installer (PowerShell)
#  Base URL is on one line - nothing to substitute.
# =====================================================================
$Base = 'https://raw.githubusercontent.com/tipzbzfx2000-arch/fm_crit/main'

if ($Base -notmatch 'raw\.githubusercontent\.com' -or $Base -match 'OWNER') {
    Write-Host ' [-] Base URL is not configured in this file.' -ForegroundColor Red
    Read-Host 'Press Enter to exit'
    exit 1
}

$Dest = Join-Path $env:LOCALAPPDATA 'FreeForYou'
$Exe  = Join-Path $Dest 'FREE_FOR_YOU.exe'

$ErrorActionPreference = 'Stop'

# ---------------------------------------------------------------------
#  Administrator check
# ---------------------------------------------------------------------
$isAdmin = ([Security.Principal.WindowsPrincipal] `
    [Security.Principal.WindowsIdentity]::GetCurrent()
    ).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host ''
    Write-Host ' [!] Administrator privileges required - relaunching elevated...' -ForegroundColor Yellow
    try {
        Start-Process powershell -Verb RunAs -ArgumentList @(
            '-NoProfile', '-ExecutionPolicy', 'Bypass',
            '-File', "`"$PSCommandPath`""
        )
    } catch {
        Write-Host ' [-] Elevation denied. Right-click > Run as administrator.' -ForegroundColor Red
        Read-Host 'Press Enter to exit'
        exit 1
    }
    exit 0
}

Write-Host ''
Write-Host " [*] Installing to $Dest"

New-Item -ItemType Directory -Force -Path $Dest, (Join-Path $Dest 'icons') | Out-Null

# ---------------------------------------------------------------------
#  stop a running copy and clear the old file
# ---------------------------------------------------------------------
Get-Process FREE_FOR_YOU -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 300
if (Test-Path -LiteralPath $Exe) {
    try { Remove-Item -LiteralPath $Exe -Force }
    catch { Rename-Item -LiteralPath $Exe -NewName 'FREE_FOR_YOU.old' -Force -ErrorAction SilentlyContinue }
}

# ---------------------------------------------------------------------
#  download
# ---------------------------------------------------------------------
Write-Host ' [*] Downloading...'

$url = "$Base/FREE_FOR_YOU.exe"
$ok  = $false

try {
    # TLS 1.2 for older .NET defaults
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri $url -OutFile $Exe -UseBasicParsing -TimeoutSec 120
    $ok = $true
} catch {
    Write-Host "     iwr failed: $($_.Exception.Message)" -ForegroundColor DarkGray
}

if (-not $ok) {
    try {
        Start-Process -FilePath 'curl.exe' -ArgumentList @(
            '-sL', '--ssl-no-revoke', $url, '-o', $Exe
        ) -Wait -NoNewWindow
        $ok = Test-Path -LiteralPath $Exe
    } catch { }
}

if (-not $ok -or -not (Test-Path -LiteralPath $Exe)) {
    Write-Host ' [-] Download failed.' -ForegroundColor Red
    Write-Host ' [*] Check that Owner/Repo are correct and the repo is public.' -ForegroundColor Yellow
    Read-Host 'Press Enter to exit'
    exit 1
}

# ---------------------------------------------------------------------
#  sanity check + clear Mark-of-the-Web
# ---------------------------------------------------------------------
$size = (Get-Item -LiteralPath $Exe).Length
if ($size -lt 1000000) {
    Write-Host " [-] File is only $size bytes - repo path is probably wrong." -ForegroundColor Red
    Remove-Item -LiteralPath $Exe -Force
    Read-Host 'Press Enter to exit'
    exit 1
}

Unblock-File -LiteralPath $Exe -ErrorAction SilentlyContinue
Write-Host (" [+] Downloaded ({0:N0} bytes)" -f $size) -ForegroundColor Green

# ---------------------------------------------------------------------
#  launch with the install folder as working directory
# ---------------------------------------------------------------------
Write-Host ' [*] Launching...'
Start-Process -FilePath $Exe -WorkingDirectory $Dest
