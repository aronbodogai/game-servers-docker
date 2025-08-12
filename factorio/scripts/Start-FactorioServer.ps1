param(
  [switch]$Build,
  [switch]$DownloadFromRemote,
  [string]$Remote = 'msdrive:saves/factorio',
  [string]$RemoteSave,
  [string]$SaveZipName = '_autogen.zip',
  [int]$AutoSyncMinutes = 0
)

# Ensure Docker Desktop is running
$dockerExe = "C:\\Program Files\\Docker\\Docker\\Docker Desktop.exe"
if (Test-Path $dockerExe) {
  try { Start-Process -FilePath $dockerExe -WindowStyle Minimized -ErrorAction SilentlyContinue } catch {}
}

# Wait for engine
$ready = $false
for ($i=0; $i -lt 90; $i++) {
  try { docker info --format '{{.ServerVersion}}' | Out-Null; if ($LASTEXITCODE -eq 0) { $ready = $true; break } } catch {}
  Start-Sleep -Seconds 2
}
if (-not $ready) { throw "Docker engine not ready. Start Docker Desktop and retry." }

# Build optionally
if ($Build.IsPresent) {
  docker compose -f "$PSScriptRoot\..\docker-compose.yml" build
  if ($LASTEXITCODE -ne 0) { throw "Build failed." }
}

# Ensure data dirs exist
$base = (Resolve-Path "$PSScriptRoot\..\").Path
$mods = Join-Path $base 'data/mods'
$saves = Join-Path $base 'data/saves'
New-Item -ItemType Directory -Force -Path $mods,$saves | Out-Null

function Test-RcloneAvailable {
  $rc = Get-Command rclone -ErrorAction SilentlyContinue
  return [bool]$rc
}

function New-FactorioSave {
  param(
    [string]$ComposePath,
    [string]$SaveName = '_autogen.zip'
  )
  $mapGenLocal = Join-Path $base 'config/map-gen-settings.json'
  Write-Host "Creating save $SaveName..." -ForegroundColor Cyan
  if (Test-Path $mapGenLocal) {
    docker compose -f $ComposePath run --rm --entrypoint /opt/factorio/bin/x64/factorio factorio --map-gen-settings "/opt/factorio/data/map-gen-settings.json" --create "/opt/factorio/saves/$SaveName"
  } else {
    docker compose -f $ComposePath run --rm --entrypoint /opt/factorio/bin/x64/factorio factorio --create "/opt/factorio/saves/$SaveName"
  }
  if ($LASTEXITCODE -ne 0) { throw "Failed to create save." }
  Write-Host "Save created at data/saves/$SaveName" -ForegroundColor Green
}

function Sync-FromRemote {
  param(
    [string]$RemoteRoot,
    [string]$ModsPath,
    [string]$SavesPath,
    [string]$SaveZipName
  )
  if (-not (Test-RcloneAvailable)) { Write-Warning "rclone not found in PATH; skipping remote download."; return }
  Write-Host "Downloading mods and the specific save '$SaveZipName' from $RemoteRoot..." -ForegroundColor Cyan
  $remoteMods = ($RemoteRoot.TrimEnd('/','\\') + '/mods')
  rclone copy $remoteMods $ModsPath --create-empty-src-dirs
  if ($LASTEXITCODE -ne 0) { Write-Warning "rclone mods copy failed." }
  # Fetch only the specific save zip into the saves folder
  $remoteSave = ($RemoteRoot.TrimEnd('/','\\') + '/saves/' + $SaveZipName)
  rclone copyto $remoteSave (Join-Path $SavesPath $SaveZipName)
  if ($LASTEXITCODE -ne 0) { Write-Warning "rclone save copy failed for $SaveZipName." }
}

function Ensure-AutoSyncTask {
  param(
    [int]$Minutes,
    [string]$RemoteRoot,
    [string]$ModsPath,
    [string]$SavesPath
  )
  if ($Minutes -le 0) { return }
  if (-not (Test-RcloneAvailable)) { Write-Warning "rclone not found; auto-sync task will not be created."; return }
  $taskName = 'FactorioAutoSync'
  $modsRemote = (Join-Path $RemoteRoot 'mods')
  $savesRemote = (Join-Path $RemoteRoot 'saves')
  $escapedMods = ($ModsPath -replace '"','`"')
  $escapedSaves = ($SavesPath -replace '"','`"')
  $escapedModsRemote = ($modsRemote -replace '"','`"')
  $escapedSavesRemote = ($savesRemote -replace '"','`"')
  $cmd = "rclone copy `"$escapedMods`" `"$escapedModsRemote`"; rclone copy `"$escapedSaves`" `"$escapedSavesRemote`""
  $psCmd = "powershell.exe -NoProfile -WindowStyle Hidden -Command `"$cmd`""
  try {
    schtasks /Query /TN $taskName | Out-Null
    $exists = $LASTEXITCODE -eq 0
  } catch { $exists = $false }
  if ($exists) {
    schtasks /Change /TN $taskName /TR $psCmd | Out-Null
    schtasks /Change /TN $taskName /SC MINUTE /MO $Minutes | Out-Null
  } else {
    schtasks /Create /SC MINUTE /MO $Minutes /TN $taskName /TR $psCmd /F | Out-Null
  }
  Write-Host "Auto-sync scheduled task ensured (every $Minutes min)." -ForegroundColor Green
  # Persist config for Stop script
  try {
    $stateDir = Join-Path $base 'data'
    New-Item -ItemType Directory -Force -Path $stateDir | Out-Null
    Set-Content -Path (Join-Path $stateDir '.remote.txt') -Value $RemoteRoot -NoNewline
    Set-Content -Path (Join-Path $stateDir '.autosync_minutes.txt') -Value "$Minutes" -NoNewline
  } catch { Write-Warning "Failed to persist auto-sync settings: $($_.Exception.Message)" }
}

# Initialize from remote or create save (default)
$composePath = Join-Path $base 'docker-compose.yml'
$existingSave = Get-ChildItem -Path $saves -Filter *.zip -ErrorAction SilentlyContinue | Select-Object -First 1
if ($DownloadFromRemote) {
  $remoteRootToPersist = $Remote
  if ($RemoteSave) {
    if (-not (Test-RcloneAvailable)) { throw "rclone not found in PATH; cannot download $RemoteSave." }
    $name = Split-Path -Path $RemoteSave -Leaf
    Write-Host "Downloading specific save: $RemoteSave -> $name" -ForegroundColor Cyan
    rclone copyto $RemoteSave (Join-Path $saves $name)
    if ($LASTEXITCODE -ne 0) { throw "Failed to download save from $RemoteSave" }
    try { Set-Content -Path (Join-Path $saves '.save_name.txt') -Value $name -NoNewline } catch {}
    # Try to infer remote root from RemoteSave by stripping trailing /saves/<file>
    if (-not $Remote) { $remoteRootToPersist = ($RemoteSave -replace '/saves/[^/]+$','') }
  } else {
    Sync-FromRemote -RemoteRoot $Remote -ModsPath $mods -SavesPath $saves -SaveZipName $SaveZipName
    # Write marker so container loads this save
    try { Set-Content -Path (Join-Path $saves '.save_name.txt') -Value $SaveZipName -NoNewline } catch {}
  }
  if ($remoteRootToPersist) { try { Set-Content -Path (Join-Path $base 'data/.remote.txt') -Value $remoteRootToPersist -NoNewline } catch {} }
} else {
  # Always create a fresh save when no download requested
  if ($existingSave) { Write-Host "Existing save found: $($existingSave.Name). A new save will be created." -ForegroundColor Yellow }
  New-FactorioSave -ComposePath $composePath
}

# Up
docker compose -f "$PSScriptRoot\..\docker-compose.yml" up -d
if ($LASTEXITCODE -ne 0) { throw "Failed to start container" }

Ensure-AutoSyncTask -Minutes $AutoSyncMinutes -RemoteRoot $Remote -ModsPath $mods -SavesPath $saves

Write-Host "Factorio server started (container: factorio_server). Use Tail-FactorioLogs.ps1 to watch logs."
