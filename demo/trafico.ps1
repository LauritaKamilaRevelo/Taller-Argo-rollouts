param([Parameter(Mandatory)][string]$Servicio)
$script = "for i in `$(seq 1 100); do curl -s -m 2 -w ' %{http_code}' http://$Servicio/api/version | sed -E 's/.*`"version`":`"([^`"]*)`".* ([0-9]+)`$/\1  HTTP \2/'; echo; done"
kubectl run -n rollouts-demo "curl-$(Get-Random -Maximum 99999)" --rm -i --restart=Never --quiet --image=curlimages/curl -- sh -c $script 2>$null |
    Where-Object { $_ -match 'HTTP' } | Group-Object | Sort-Object Name |
    ForEach-Object { '{0,5}  {1}' -f $_.Count, $_.Name }
