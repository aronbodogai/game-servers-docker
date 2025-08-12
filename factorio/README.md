# Factorio Server

Unified PowerShell scripts to build, initialize/download saves, start, tail logs, and stop with automatic sync.

## Prereqs
- Windows with Docker Desktop installed and running
- PowerShell 5+ (default on Windows)
- Optional: rclone in PATH if you want remote sync (defaults to `msdrive:saves/factorio`). Configure your remote first (`rclone config`).

## Layout
- `docker-compose.yml` – container definition
- `docker/` – image Dockerfile and entrypoint script
- `config/` – server settings and map gen settings (mounted read-only)
- `data/mods`, `data/saves` – persisted content
- `scripts/Start-FactorioServer.ps1` – build/init/download/start + optional auto-sync task
- `scripts/Stop-FactorioServer.ps1` – stop + final sync + remove auto-sync
- `scripts/Tail-FactorioLogs.ps1` – follow server logs

## Usage
Start (build if needed), by default creates a NEW save every time (unless -DownloadFromRemote is used):
```
PowerShell -File .\scripts\Start-FactorioServer.ps1
```

Force build:
```
PowerShell -File .\scripts\Start-FactorioServer.ps1 -Build
```

Download a specific save zip from remote before starting (mods are synced fully):
```
PowerShell -File .\scripts\Start-FactorioServer.ps1 -DownloadFromRemote -Remote "msdrive:saves/factorio" -SaveZipName "myworld.zip"
```

Enable periodic auto-sync to remote while running (every 15 minutes):
```
PowerShell -File .\scripts\Start-FactorioServer.ps1 -AutoSyncMinutes 15 -Remote "msdrive:saves/factorio"
```

Tail logs:
```
PowerShell -File .\scripts\Tail-FactorioLogs.ps1
```

Stop (also performs a final sync and removes auto-sync task):
```
PowerShell -File .\scripts\Stop-FactorioServer.ps1
```

## Notes
- If `config/map-gen-settings.json` exists, it is used when creating a new save.
- Auto-sync uses a Windows Scheduled Task named `FactorioAutoSync`. It is updated/created on start and deleted on stop.
- The selected remote is persisted to `data/.remote.txt` so Stop can use the same destination.
- Remote sync is best-effort; failures are logged as warnings and won't prevent start/stop.
- Container entrypoint prefers a specific save if `data/saves/.save_name.txt` exists and matches a file; else it creates one or loads latest.
