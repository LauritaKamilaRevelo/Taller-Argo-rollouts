param([switch]$Silencioso)
Get-CimInstance Win32_Process |
    Where-Object { $_.CommandLine -match 'kubectl-argo-rollouts(\.exe)?"? dashboard' -or $_.CommandLine -match 'kubectl(\.exe)?"? proxy --port=8001' } |
    ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue }
if (-not $Silencioso) { Write-Host 'Dashboard y proxy detenidos.' }
