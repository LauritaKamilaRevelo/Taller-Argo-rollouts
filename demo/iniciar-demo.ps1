param([switch]$SinNavegador)

$ErrorActionPreference = 'Stop'
$root = $PSScriptRoot
$ns = 'rollouts-demo'

function Paso($t) { Write-Host "`n==> $t" -ForegroundColor Cyan }

Paso 'Docker Desktop'
docker info *> $null
if ($LASTEXITCODE -ne 0) {
    Start-Process 'C:\Program Files\Docker\Docker\Docker Desktop.exe'
    for ($i = 0; $i -lt 60; $i++) {
        Start-Sleep 5
        docker info *> $null
        if ($LASTEXITCODE -eq 0) { break }
    }
}
Write-Host 'Docker listo'

Paso 'Cluster minikube'
$ErrorActionPreference = 'Continue'
kubectl get nodes *> $null
if ($LASTEXITCODE -eq 0) {
    Write-Host 'minikube ya estaba encendido'
} else {
    Write-Host 'Encendiendo minikube (puede tardar 1-3 minutos)...'
    minikube start
}
$ErrorActionPreference = 'Stop'

Paso 'Controlador de Argo Rollouts'
kubectl -n argo-rollouts rollout status deploy/argo-rollouts --timeout=180s

Paso 'Imagenes de la Tienda (v1, v2, v3) dentro de minikube'
$ErrorActionPreference = 'Continue'
$imagenes = minikube image ls 2>$null
foreach ($v in 'v1', 'v2', 'v3') {
    if ($imagenes -match "tienda:$v") {
        Write-Host "tienda:$v ya existe"
    } else {
        Write-Host "Construyendo tienda:$v ..."
        minikube image build -t "tienda:$v" --build-opt="opt=build-arg:VERSION=$v" "$root\..\app" | Select-Object -Last 1
    }
}
$ErrorActionPreference = 'Stop'

Paso 'Aplicacion en v1 (azul)'
& "$root\reiniciar-demo.ps1"

Paso 'Dashboard (http://localhost:3100) y proxy de Kubernetes (puerto 8001)'
& "$root\detener-demo.ps1" -Silencioso
Start-Process -WindowStyle Hidden -FilePath (Get-Command kubectl-argo-rollouts).Source -ArgumentList 'dashboard', '-n', $ns
Start-Process -WindowStyle Hidden -FilePath 'kubectl' -ArgumentList 'proxy', '--port=8001'
Start-Sleep 4

$app = "http://localhost:8001/api/v1/namespaces/$ns/services"
$urls = @(
    "http://localhost:3100/rollouts/rollout/$ns/app-canary",
    "$app/app-canary:80/proxy/",
    "http://localhost:3100/rollouts/rollout/$ns/app-bluegreen",
    "$app/app-bluegreen-active:80/proxy/",
    "$app/app-bluegreen-preview:80/proxy/"
)
if (-not $SinNavegador) { foreach ($u in $urls) { Start-Process $u; Start-Sleep 1 } }

Write-Host "`nListo. Pestanas de la demo:" -ForegroundColor Green
Write-Host '  1. Dashboard Canary'
Write-Host '  2. Tienda - Canary (lo que ven los usuarios)'
Write-Host '  3. Dashboard Blue-Green'
Write-Host '  4. Tienda - Blue-Green ACTIVE (usuarios)'
Write-Host '  5. Tienda - Blue-Green PREVIEW (validacion)'
$urls | ForEach-Object { Write-Host "     $_" -ForegroundColor DarkGray }
Write-Host "`nEn ESTA ventana ya puedes usar 'kubectl argo rollouts ...' y '.\trafico.ps1'." -ForegroundColor Green
