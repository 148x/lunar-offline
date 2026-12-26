$PidFile = Join-Path $PSScriptRoot "run\backend.pid"
if (-not (Test-Path -LiteralPath $PidFile)) {
    Write-Host "LunarFake not running (no pid file)"
    exit 0
}
$backendPid = [int](Get-Content -LiteralPath $PidFile -Raw)
$proc = Get-Process -Id $backendPid -ErrorAction SilentlyContinue
if ($proc) {
    Stop-Process -Id $backendPid -Force
    Write-Host "stopped LunarFake (pid $backendPid)"
} else {
    Write-Host "LunarFake was not running (stale pid $backendPid)"
}
Remove-Item -LiteralPath $PidFile -Force -ErrorAction SilentlyContinue
