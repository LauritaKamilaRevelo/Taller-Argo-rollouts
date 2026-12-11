$ErrorActionPreference = 'Continue'
$root = $PSScriptRoot
$ns = 'rollouts-demo'
$manifiestos = @('-f', "$root\..\k8s\canary-rollout.yaml", '-f', "$root\..\k8s\bluegreen-rollout.yaml")

kubectl get namespace $ns *> $null
if ($LASTEXITCODE -ne 0) { kubectl create namespace $ns | Out-Null }

Write-Host 'Borrando la version anterior de la demo...'
kubectl delete @manifiestos --ignore-not-found --wait=true --timeout=90s | Out-Null
kubectl delete pod -n $ns --all --wait=true --timeout=60s *> $null

Write-Host 'Creando las aplicaciones en v1...'
kubectl apply @manifiestos

Write-Host 'Esperando a que los Pods esten listos...'
kubectl argo rollouts status app-canary -n $ns --timeout 180s | Out-Null
kubectl argo rollouts status app-bluegreen -n $ns --timeout 180s | Out-Null
kubectl argo rollouts list rollouts -n $ns
