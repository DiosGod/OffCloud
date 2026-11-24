﻿# Registra la tarea programada del backup diario de la BD. EJECUTAR COMO
# ADMINISTRADOR (volver a ejecutarlo la reemplaza):
#
#   powershell -ExecutionPolicy Bypass -File D:\OffCloud\server\deploy\install_tasks.ps1
#
# - "OffCloud Backup DB": copia app.db a <Root>\backups cada día a las 04:00
#   (si el PC estaba apagado, al encenderlo). Corre como SYSTEM.
#
# El server NO arranca solo: se lanza a mano con D:\OffCloud\server\start_server.bat
# (decisión del 2026-11-24). Si queda la tarea "OffCloud Server" de versiones
# anteriores (v0.1.0-v0.1.2), este script para ese server y la borra.

param([string]$Root = "D:\OffCloud")
$ErrorActionPreference = "Stop"

$isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole(
    [Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { throw "Ejecuta este script en un PowerShell abierto como administrador." }

$server = Join-Path $Root "server"

# --- Quitar el arranque automático antiguo ---
if (Get-ScheduledTask -TaskName "OffCloud Server" -ErrorAction SilentlyContinue) {
    # Parar la tarea solo cierra el cmd: el python de uvicorn que lanzó (como
    # SYSTEM) sigue vivo, así que se cierra aparte.
    Stop-ScheduledTask -TaskName "OffCloud Server" -ErrorAction SilentlyContinue
    Get-CimInstance Win32_Process -Filter "Name='python.exe'" |
        Where-Object { $_.CommandLine -match 'uvicorn app\.main:app' -and $_.CommandLine -match '--port 8000' } |
        ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
    Unregister-ScheduledTask -TaskName "OffCloud Server" -Confirm:$false
    Write-Host "Quitado el arranque automático (tarea 'OffCloud Server') y parado ese server."
}

# --- Backup diario de la BD ---
$principal = New-ScheduledTaskPrincipal -UserId "SYSTEM" -LogonType ServiceAccount -RunLevel Highest
$action = New-ScheduledTaskAction -Execute "cmd.exe" `
    -Argument "/c `"`"$server\venv\Scripts\python.exe`" `"$server\deploy\backup_db.py`" `"$Root\backups`" >> `"$Root\logs\backup.log`" 2>&1`"" `
    -WorkingDirectory $server
$trigger = New-ScheduledTaskTrigger -Daily -At "04:00"
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries `
    -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 30)
Register-ScheduledTask -TaskName "OffCloud Backup DB" -Force -Action $action -Trigger $trigger `
    -Settings $settings -Principal $principal `
    -Description "Copia diaria de app.db a $Root\backups (conserva 30)" | Out-Null

Get-ScheduledTask -TaskName "OffCloud*" | Select-Object TaskName, State | Format-Table
Write-Host "Para arrancar el server: doble clic en $server\start_server.bat"
