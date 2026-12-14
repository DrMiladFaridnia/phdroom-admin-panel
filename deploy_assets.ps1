# deploy_assets.ps1 — بارگذاری همهٔ تصاویر به MEDIA_ROOT سرور
#
# مقصد: /var/www/smart_admin/media/app_assets/images/...
# URL:  http://SERVER/media/app_assets/images/...
#
# اجرا از pages/:
#   powershell -ExecutionPolicy Bypass -File .\deploy_assets.ps1

param(
  [string]$Server = '95.38.160.30',
  [string]$User = 'root',
  [string]$KeyPath = "$env:USERPROFILE\.ssh\ar-bahar-neko-privatekey.pem",
  [string]$RemoteMedia = '/var/www/smart_admin/media'
)

$ErrorActionPreference = 'Stop'
$LocalImages = Join-Path $PSScriptRoot 'assets\images'

if (-not (Test-Path $LocalImages)) {
  throw "images not found: $LocalImages"
}
if (-not (Test-Path $KeyPath)) {
  throw "SSH key missing at $KeyPath"
}

$Tar = Join-Path $env:TEMP 'hatef_app_assets_images.tar.gz'
if (Test-Path $Tar) { Remove-Item $Tar -Force }

Write-Host "==> packing $LocalImages ..." -ForegroundColor Cyan
Push-Location (Join-Path $PSScriptRoot 'assets')
try {
  tar -czf $Tar images
} finally {
  Pop-Location
}
Get-Item $Tar | ForEach-Object {
  Write-Host ("archive: {0:N1} MB" -f ($_.Length / 1MB))
}

Write-Host "==> upload to $User@$Server ..." -ForegroundColor Cyan
Write-Host "    (اگر SSH بنر timeout داد، sshd سرور را ری‌استارت کنید؛ تصاویر فقط از سرور لود می‌شوند)" -ForegroundColor Yellow
$scpOk = $false
foreach ($attempt in 1..3) {
  Write-Host "    attempt $attempt/3 ..."
  & scp -i $KeyPath -o ConnectTimeout=90 -o ConnectionAttempts=2 -o ServerAliveInterval=10 `
    -o ServerAliveCountMax=6 -o IPQoS=throughput `
    $Tar "${User}@${Server}:/tmp/hatef_app_assets_images.tar.gz"
  if ($LASTEXITCODE -eq 0) { $scpOk = $true; break }
  Start-Sleep -Seconds 5
}
if (-not $scpOk) {
  throw "SCP failed (sshd banner?). بعد از درست شدن SSH دوباره: powershell -File .\deploy_assets.ps1"
}

Write-Host '==> extract + perms on server ...' -ForegroundColor Cyan
ssh -i $KeyPath -o ConnectTimeout=40 "$User@$Server" @"
set -e
mkdir -p $RemoteMedia/app_assets
tar -xzf /tmp/hatef_app_assets_images.tar.gz -C $RemoteMedia/app_assets
chmod -R a+rX $RemoteMedia/app_assets
chown -R www-data:www-data $RemoteMedia/app_assets || true
du -sh $RemoteMedia/app_assets/images
find $RemoteMedia/app_assets/images -type f | wc -l
test -f $RemoteMedia/app_assets/images/widget_images/authentication_images/back.png \
  && echo SAMPLE_OK || echo SAMPLE_MISSING
curl -s -o /dev/null -w 'HTTP %{http_code}\n' \
  -H 'Host: $Server' \
  http://127.0.0.1/media/app_assets/images/widget_images/authentication_images/back.png
echo UPLOADED_OK
"@

Write-Host ''
Write-Host 'تمام. نمونه:' -ForegroundColor Green
Write-Host ("  http://{0}/media/app_assets/images/widget_images/authentication_images/back.png" -f $Server)
