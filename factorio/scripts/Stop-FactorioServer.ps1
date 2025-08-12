# Stop and remove container
$compose = "$PSScriptRoot\..\docker-compose.yml"
docker compose -f $compose down
if ($LASTEXITCODE -ne 0) { throw "Failed to stop container" }

# Final sync to remote (if rclone available)
function Test-RcloneAvailable { return [bool](Get-Command rclone -ErrorAction SilentlyContinue) }
if (Test-RcloneAvailable) {
	$base = (Resolve-Path "$PSScriptRoot\..\").Path
	$mods = Join-Path $base 'data/mods'
	$saves = Join-Path $base 'data/saves'
	$remoteFile = Join-Path (Join-Path $base 'data') '.remote.txt'
	if (Test-Path $remoteFile) { $remote = Get-Content $remoteFile -Raw } else { $remote = 'msdrive:saves/factorio' }
	Write-Host "Syncing mods and saves to $remote..." -ForegroundColor Cyan
	rclone copy $mods (Join-Path $remote 'mods')
	if ($LASTEXITCODE -ne 0) { Write-Warning "rclone mods copy failed." }
	rclone copy $saves (Join-Path $remote 'saves')
	if ($LASTEXITCODE -ne 0) { Write-Warning "rclone saves copy failed." }
}

# Remove auto-sync scheduled task if exists
try { schtasks /Delete /TN 'FactorioAutoSync' /F | Out-Null } catch {}

Write-Host "Factorio server stopped."
