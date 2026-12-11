$ErrorActionPreference = 'Continue'
Set-Location $PSScriptRoot
$ns = 'rollouts-demo'
$numero = 0

function Titulo($texto) {
    $script:numero++
    Write-Host ''
    Write-Host ('=' * 70) -ForegroundColor DarkCyan
    Write-Host " PASO $script:numero. $texto" -ForegroundColor Cyan
    Write-Host ('=' * 70) -ForegroundColor DarkCyan
}

function Decir($texto) { Write-Host "  Explica: $texto" -ForegroundColor Gray }
function Mirar($texto) { Write-Host "  Muestra: $texto" -ForegroundColor Magenta }

function Ejecutar($comando) {
    Write-Host ''
    Write-Host "  PS> $comando" -ForegroundColor Yellow
    Read-Host '  [Enter para ejecutar]' | Out-Null
    Invoke-Expression $comando
}

function Pausa { Read-Host "`n  [Enter para continuar]" | Out-Null }

function Estado($rollout) {
    $t = kubectl argo rollouts get rollout $rollout -n $ns 2>$null | Out-String
    $t = $t -replace '\x1b\[[0-9;]*m', ''
    [pscustomobject]@{
        Status = if ($t -match 'Status:\s+\S+\s+(\w+)') { $Matches[1] } else { '' }
        Paso   = if ($t -match 'Step:\s+(\S+)') { $Matches[1] } else { '' }
        Peso   = if ($t -match 'ActualWeight:\s+(\d+)') { $Matches[1] } else { '' }
    }
}

function EsperarPaso($rollout, $paso, $mensaje) {
    Write-Host "  $mensaje" -ForegroundColor DarkGray
    $ultimo = ''
    for ($i = 0; $i -lt 150; $i++) {
        $e = Estado $rollout
        $linea = if ($e.Paso) { "  ... paso $($e.Paso), trafico a la nueva version $($e.Peso)%, $($e.Status)" } else { "  ... $($e.Status)" }
        if ($linea -ne $ultimo) { Write-Host $linea -ForegroundColor DarkGray; $ultimo = $linea }
        if ($e.Paso -eq $paso -and $e.Status -eq 'Paused') { return }
        Start-Sleep 2
    }
}

Clear-Host
Write-Host 'DEMO ARGO ROLLOUTS - TIENDA UDLA' -ForegroundColor Green
Write-Host 'v1 = azul   v2 = verde (envio gratis)   v3 = naranja (con errores 500)' -ForegroundColor Green
Write-Host 'Pestanas: 1 Dashboard Canary | 2 Tienda Canary | 3 Dashboard Blue-Green | 4 Active | 5 Preview'

Titulo 'Estado inicial: todo en v1'
Decir 'Uso un Rollout en vez de un Deployment, con 5 replicas: cada Pod es el 20% del trafico.'
Decir 'Hay pausas manuales en 20% y 80%, y pausas de 60 segundos en 40% y 60%.'
Ejecutar "kubectl argo rollouts get rollout app-canary -n $ns"
Mirar 'pestana 2: todo azul.'
Pausa

Titulo 'Canary: publicar v2 (se detiene en 20%)'
Ejecutar "kubectl argo rollouts set image app-canary app=tienda:v2 -n $ns"
EsperarPaso 'app-canary' '1/8' 'Esperando que llegue al 20%...'
Decir 'Argo creo solo 1 Pod de v2 y se detuvo. Si tuviera un error, solo lo veria el 20%.'
Mirar 'pestana 2 (F5): cuadros verdes entre los azules. Pestana 1: paso Pause.'
Pausa

Titulo 'Comprobar el reparto del trafico'
Ejecutar '.\trafico.ps1 app-canary'
Decir 'De 100 peticiones, cerca de 20 las responde v2.'
Pausa

Titulo 'Promocion manual: 40% -> 60% -> 80%'
Decir 'Valide la v2 y la promuevo. Sube a 40%, espera 60 s, sube a 60%, espera 60 s y se detiene en 80%.'
Ejecutar "kubectl argo rollouts promote app-canary -n $ns"
Mirar 'pestana 2: el verde va ganando en la cuadricula y en las barras (unos 2 minutos).'
EsperarPaso 'app-canary' '7/8' 'Esperando que llegue al 80%...'
Decir 'Llego al 80% y se detuvo para la validacion final.'
Pausa

Titulo 'Promocion final al 100%'
Ejecutar "kubectl argo rollouts promote app-canary -n $ns"
kubectl argo rollouts status app-canary -n $ns --timeout 120s | Select-Object -Last 1
Mirar 'pestana 2 (F5): todo verde. v2 es la version estable.'
Pausa

Titulo 'Simular un problema: publicar v3 con errores'
Decir 'La v3 trae un carrito nuevo, pero la mitad de sus respuestas son HTTP 500.'
Ejecutar "kubectl argo rollouts set image app-canary app=tienda:v3 -n $ns"
EsperarPaso 'app-canary' '1/8' 'Esperando que llegue al 20%...'
Mirar 'pestana 2 (F5): cuadros naranjas y rojos, y ERROR sube.'
Pausa

Titulo 'Ver los errores en el trafico'
Ejecutar '.\trafico.ps1 app-canary'
Decir 'Hay errores 500, pero solo en el 20% del trafico. El 80% de los usuarios no lo nota.'
Pausa

Titulo 'Rollback inmediato con abort'
Ejecutar "kubectl argo rollouts abort app-canary -n $ns"
Start-Sleep 5
Decir 'Con abort todo el trafico vuelve a v2 en segundos y la v3 se apaga.'
Mirar 'pestana 2: desaparece el rojo y ERROR baja a 0%.'
Pausa

Titulo 'Dejar el Rollout sano con undo'
Decir 'Tras el abort queda Degraded, porque la definicion todavia pide v3. Undo vuelve a la revision anterior.'
Ejecutar "kubectl argo rollouts undo app-canary -n $ns"
kubectl argo rollouts status app-canary -n $ns --timeout 120s | Select-Object -Last 1
Pausa

Titulo 'Blue-Green: publicar v2 en preview'
Decir 'En Blue-Green la v2 se levanta completa en paralelo. Los usuarios (active) siguen en v1.'
Mirar 'pestanas 4 y 5: las dos en azul.'
Ejecutar "kubectl argo rollouts set image app-bluegreen app=tienda:v2 -n $ns"
EsperarPaso 'app-bluegreen' '' 'Esperando que la v2 este lista en preview...'
Mirar 'pestana 4 (F5): sigue azul. Pestana 5 (F5): verde, lista para validar.'
Pausa

Titulo 'Blue-Green: promocion manual'
Decir 'La apruebo y el cambio es instantaneo: todos pasan a v2 a la vez, sin mezcla.'
Ejecutar "kubectl argo rollouts promote app-bluegreen -n $ns"
Mirar 'pestana 4 (F5): verde.'
Write-Host '  OJO: haz el siguiente paso antes de 30 segundos para que el rollback sea instantaneo.' -ForegroundColor Red
Pausa

Titulo 'Blue-Green: rollback'
Decir 'La v1 sigue viva 30 segundos (scaleDownDelaySeconds), asi que volver es inmediato.'
Ejecutar "kubectl argo rollouts undo app-bluegreen -n $ns"
Start-Sleep 5
if ((Estado 'app-bluegreen').Status -eq 'Paused') {
    Write-Host '  Pasaron mas de 30 s: la v1 se creo de nuevo en preview. La promuevo para terminar.' -ForegroundColor DarkGray
    kubectl argo rollouts promote app-bluegreen -n $ns
}
kubectl argo rollouts status app-bluegreen -n $ns --timeout 120s | Select-Object -Last 1
Mirar 'pestana 4 (F5): vuelve a azul.'
Pausa

Titulo 'Cierre'
Ejecutar "kubectl argo rollouts list rollouts -n $ns"
Decir 'Canary limita el impacto de un error: con v3 solo el 20% vio fallos y el abort lo corrigio.'
Decir 'Blue-Green valida la version completa antes de exponerla y cambia de forma limpia.'
Write-Host "`nFin de la demo. Para repetirla: .\reiniciar-demo.ps1" -ForegroundColor Green
