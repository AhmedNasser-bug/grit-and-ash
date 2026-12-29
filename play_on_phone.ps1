param(
    [switch]$Rebuild,
    [int]$Port = 8765
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
$WebDir = Join-Path $Root "build\web"
$Godot = "D:\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe"

if ($Rebuild -or -not (Test-Path (Join-Path $WebDir "index.html"))) {
    New-Item -ItemType Directory -Force -Path $WebDir | Out-Null
    Write-Host "Exporting Web build from Godot 4.7.2..." -ForegroundColor Yellow
    & $Godot --headless --path $Root --export-release "Web" (Join-Path $WebDir "index.html")
    if ($LASTEXITCODE -ne 0) {
        throw "Godot Web export failed with exit code $LASTEXITCODE"
    }
}

$IpObj = Get-NetIPAddress -AddressFamily IPv4 |
    Where-Object { $_.IPAddress -notlike "127.*" -and $_.IPAddress -notlike "169.254.*" -and $_.InterfaceAlias -notlike "*WSL*" -and $_.InterfaceAlias -notlike "*Hyper-V*" } |
    Select-Object -First 1
$LanIp = if ($IpObj) { $IpObj.IPAddress } else { "127.0.0.1" }

Write-Host ""
Write-Host "====================================================" -ForegroundColor Cyan
Write-Host "  GRIT & ASH - Local Wi-Fi Phone Server" -ForegroundColor Yellow
Write-Host "  Open on your phone: http://${LanIp}:${Port}" -ForegroundColor Green
Write-Host "  Press Ctrl+C to stop." -ForegroundColor Gray
Write-Host "====================================================" -ForegroundColor Cyan
Write-Host ""

python -c @"
import http.server, socketserver, os
os.chdir(r'$WebDir')
class Handler(http.server.SimpleHTTPRequestHandler):
    extensions_map = {
        **http.server.SimpleHTTPRequestHandler.extensions_map,
        '.wasm': 'application/wasm',
        '.js': 'application/javascript',
        '.pck': 'application/octet-stream',
    }
    def end_headers(self):
        self.send_header('Cache-Control', 'no-cache')
        super().end_headers()
socketserver.TCPServer.allow_reuse_address = True
with socketserver.TCPServer(('0.0.0.0', $Port), Handler) as httpd:
    httpd.serve_forever()
"@
