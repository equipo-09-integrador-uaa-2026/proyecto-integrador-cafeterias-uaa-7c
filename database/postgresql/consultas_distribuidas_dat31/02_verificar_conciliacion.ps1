# DAT-31, Issue #128. Solo lectura; compara el conjunto existente con la referencia observada.
$ErrorActionPreference = 'Stop'
$expected = @{
    '1' = '1|33334|33334|0|4b985d81380a2a18f42e19286e8ae13d'
    '2' = '2|33333|33333|0|fcf2f366e74992f89032ffbf109ebde7'
    '3' = '3|33333|33333|0|6049839a2521759e03b7c1d898d06b90'
}
$sql = @'
BEGIN READ ONLY;
SET TIME ZONE 'UTC';
SELECT id_campus, count(*), count(DISTINCT id_evento),
       count(*)-count(DISTINCT id_evento),
       md5(string_agg(to_jsonb(e)::text,'|' ORDER BY id_evento))
FROM dat30_lab.eventos_sinteticos e GROUP BY id_campus ORDER BY id_campus;
COMMIT;
'@
try {
    foreach ($n in 0..3) {
        $rows = @(& docker exec "cafeterias-dat11-n$n" psql -X -w -q -t -A -F '|' -U dat11 -d "cafeterias_n$n" -v ON_ERROR_STOP=1 -c $sql)
        if ($LASTEXITCODE -ne 0) { throw "Error SQL en N$n" }
        $rows = @($rows | Where-Object { -not [string]::IsNullOrWhiteSpace($_) })
        $campuses = @(if ($n -eq 0) { '1'; '2'; '3' } else { [string]$n })
        if ($rows.Count -ne $campuses.Count) { throw "Cantidad de grupos incorrecta en N$n" }
        for ($i=0; $i -lt $campuses.Count; $i++) {
            if ($rows[$i] -cne $expected[$campuses[$i]]) { throw "Diferencia en N${n}: $($rows[$i])" }
            Write-Host "[OK] N$n | $($rows[$i])"
        }
    }
    Write-Host 'CONCILIACION APROBADA: 100000 eventos, 3 fragmentos, hashes de referencia coincidentes.'
    exit 0
} catch { Write-Host "[FALLO] $_"; exit 1 }
