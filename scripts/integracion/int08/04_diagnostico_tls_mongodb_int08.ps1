# INT-08 / P5: read-only MongoDB TLS diagnosis. No secrets printed.
$ErrorActionPreference = 'Stop'
Write-Host '===== INT08 P5: DIAGNOSTICO TLS MONGODB ====='
$rows = @(docker ps --format '{{json .}}')
if ($LASTEXITCODE -ne 0) { throw 'No se pudo consultar Docker.' }
$matches = @($rows | ForEach-Object { $_ | ConvertFrom-Json } | Where-Object { $_.Ports -match ':27018->' })
if ($matches.Count -ne 1) { throw 'No se identifico un unico contenedor con puerto publicado 27018.' }
$container = $matches[0].Names
Write-Host "Contenedor: $container"
Write-Host "Puertos: $($matches[0].Ports)"
# Query only selected fields: never print complete server options or credentials.
$js = 'try { const r=db.adminCommand({getCmdLineOpts:1}); if(r.ok===1){ const p=r.parsed||{}; const n=p.net||{}; const s=p.security||{}; printjson({consulta:true,tlsMode:(n.tls||{}).mode||(n.ssl||{}).mode||String.fromCharCode(100,105,115,97,98,108,101,100),authorization:s.authorization||null,certificateConfigured:!!((n.tls||{}).certificateKeyFile||(n.ssl||{}).PEMKeyFile),caConfigured:!!((n.tls||{}).CAFile||(n.ssl||{}).CAFile)}); }else{printjson({consulta:false,code:r.code,codeName:r.codeName});} } catch(e){printjson({consulta:false,code:e.code,codeName:e.codeName});}'
Write-Host '--- Conexion local sin TLS (diagnostico) ---'
# No login or password supplied. A successful ping does not prove authorization is disabled.
$old = $ErrorActionPreference
$ErrorActionPreference = 'Continue'
docker exec $container mongosh --norc --quiet --host 127.0.0.1 --port 27017 --eval 'printjson(db.adminCommand({ping:1}))'
$pingExit = $LASTEXITCODE
Write-Host "Codigo ping sin TLS: $pingExit"
Write-Host '--- Configuracion efectiva reportada por MongoDB ---'
docker exec $container mongosh --norc --quiet --host 127.0.0.1 --port 27017 --eval $js
$optsExit = $LASTEXITCODE
$ErrorActionPreference = $old
Write-Host "Codigo consulta: $optsExit"
Write-Host 'DIAGNOSTICO TERMINADO. Si la consulta fue denegada, TLS sigue sin confirmar.'
Write-Host 'No se modificaron contenedores, configuraciones ni datos.'
