param([string]$EvidenceDirectory = (Join-Path $PSScriptRoot '..\evidence'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$files = @(Get-ChildItem -LiteralPath (Join-Path $root 'code') -File)
$patterns = [ordered]@{
    'HTML-writing or dynamic code APIs' = 'innerHTML|outerHTML|document\.write|\beval\s*\(|new\s+Function'
    'Network or persistent browser APIs' = '\bfetch\s*\(|XMLHttpRequest|WebSocket|localStorage|sessionStorage|indexedDB|serviceWorker'
    'Credential assignment markers' = '(?i)(api[_-]?key|token|password|secret)\s*[:=]\s*["'']'
}
$lines = @('Local source inspection and dependency inventory', 'Scope: the four shipped web files and native Access objects.')
foreach ($p in $patterns.GetEnumerator()) {
    $hits = @(Select-String -LiteralPath $files.FullName -Pattern $p.Value -AllMatches)
    $lines += ($p.Key + ': ' + $hits.Count + ' matching lines')
}
$html = Get-Content -LiteralPath (Join-Path $root 'code\index.html') -Raw
$assets = @([regex]::Matches($html, '(?:src|href)="([^"]+)"') | ForEach-Object { $_.Groups[1].Value })
$lines += 'Page asset references: ' + ($assets -join ', ')
$lines += 'Node runtime for optional tests: ' + (node --version)
$baseline = @(Import-Csv -LiteralPath (Join-Path $root 'baseline\catalog.csv') | ForEach-Object {
    $_.code + '|' + $_.item + '|' + $_.on_hand
} | Sort-Object)
$webSource = Join-Path $root 'code\stock.js'
$webData = node -e "const f=require('node:fs'),vm=require('node:vm');const src=f.readFileSync(process.argv[1],'utf8');console.log(JSON.stringify(vm.runInNewContext(src+'\nequipment')))" $webSource | ConvertFrom-Json
$webRows = @($webData | ForEach-Object { $_.code + '|' + $_.name + '|' + [string]$_.onHand } | Sort-Object)
$engine = New-Object -ComObject DAO.DBEngine.120
$db = $engine.OpenDatabase((Join-Path $root 'low_code\EquipmentStock.accdb'), $false, $true)
try {
    $tables = @($db.TableDefs | Where-Object { -not $_.Name.StartsWith('MSys') })
    foreach ($table in $tables) { $lines += 'Table: ' + $table.Name + '; linked=' + [bool]$table.Connect }
    foreach ($query in $db.QueryDefs) {
        $lines += 'Query: ' + $query.Name + '; DAO type=' + $query.Type
        if ($query.Type -ne 0) { throw 'Unexpected non-select query.' }
    }
    $check = $db.QueryDefs.Item('Check stock')
    foreach ($param in $check.Parameters) {
        $lines += 'Bound parameter: ' + $param.Name + '; DAO type=' + $param.Type
    }
    $rs = $db.OpenRecordset('SELECT ItemCode, ItemName, OnHand FROM Equipment ORDER BY ItemCode', 4)
    try {
        $nativeRows = @(while (-not $rs.EOF) {
            $rs.Fields.Item('ItemCode').Value + '|' + $rs.Fields.Item('ItemName').Value + '|' + [string]$rs.Fields.Item('OnHand').Value
            $rs.MoveNext()
        })
    } finally { $rs.Close() }
    $webEqual = ($webRows -join '~') -ceq ($baseline -join '~')
    $aceEqual = ($nativeRows -join '~') -ceq ($baseline -join '~')
    $lines += "Four item names, codes and counts match baseline: browser=$webEqual; Access=$aceEqual"
    $lines += 'ACE / DAO engine: ' + $engine.Version
    if (!$webEqual -or !$aceEqual) { throw 'The sample catalogs disagree.' }
} finally { $db.Close() }
$lines += 'Dependency check scope: shipped components and versions. No external vulnerability-feed scan was performed.'
New-Item -ItemType Directory -Path $EvidenceDirectory -Force | Out-Null
$lines | Set-Content -LiteralPath (Join-Path $EvidenceDirectory 'security-inspection.txt') -Encoding utf8
$lines
