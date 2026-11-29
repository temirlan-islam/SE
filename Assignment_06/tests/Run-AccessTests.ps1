param([string]$EvidenceDirectory = (Join-Path $PSScriptRoot '..\evidence'))
$ErrorActionPreference = 'Stop'
$root = Split-Path $PSScriptRoot
$dbPath = (Resolve-Path (Join-Path $root 'low_code\EquipmentStock.accdb')).Path
$cases = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'cases.json') -Raw | ConvertFrom-Json
$engine = New-Object -ComObject DAO.DBEngine.120
$db = $engine.OpenDatabase($dbPath, $false, $true)

function Get-CatalogSnapshot($Database) {
    $record = $Database.OpenRecordset('SELECT ItemCode, OnHand FROM Equipment ORDER BY ItemCode', 4)
    try {
        while (-not $record.EOF) {
            $record.Fields.Item('ItemCode').Value + '=' + [string]$record.Fields.Item('OnHand').Value
            $record.MoveNext()
        }
    } finally { $record.Close() }
}
function Invoke-StockQuery($Query, $Item, $Quantity) {
    $Query.Parameters.Item('Enter item code').Value = $Item
    $Query.Parameters.Item('Enter quantity').Value = $Quantity
    $record = $Query.OpenRecordset(4)
    try {
        if ($record.EOF) { return [pscustomobject]@{rowCount=0; item=''; quantity=''; result=''} }
        $record.MoveLast()
        $count = $record.RecordCount
        $record.MoveFirst()
        [pscustomobject]@{rowCount=$count; item=[string]$record.Fields.Item('Item').Value
            quantity=[string]$record.Fields.Item('Quantity').Value; result=[string]$record.Fields.Item('Result').Value}
    } finally { $record.Close() }
}

try {
    New-Item -ItemType Directory -Path $EvidenceDirectory -Force | Out-Null
    $before = (Get-CatalogSnapshot $db) -join '|'
    $query = $db.QueryDefs.Item('Check stock')
    $clock = [Diagnostics.Stopwatch]::StartNew()
    $rows = foreach ($case in $cases) {
        $actual = Invoke-StockQuery $query $case.item $case.quantity
        [pscustomobject]@{id=$case.id; observed=$actual.result; rowCount=$actual.rowCount
            pass=($actual.rowCount -eq 1 -and $actual.result -ceq $case.expected)}
    }
    $clock.Stop()
    $unchanged = $before -ceq ((Get-CatalogSnapshot $db) -join '|')
    $result = [ordered]@{engine='Microsoft Access Database Engine / DAO'; version=[string]$engine.Version
        elapsedSeconds=$clock.Elapsed.TotalSeconds; inventoryUnchanged=$unchanged; rows=@($rows)}
    $result | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $EvidenceDirectory 'access-common-final.json') -Encoding utf8
    $lines = @("Microsoft Access Database Engine $($engine.Version) | DAO read-only snapshots",
        "Database: EquipmentStock.accdb | Saved query: Check stock", "")
    foreach ($pair in @(@('CAM','4'),@('MIC','4'),@('LGT','1'),@('CAM','04'))) {
        $a = Invoke-StockQuery $query $pair[0] $pair[1]
        $lines += ("Item={0}  Quantity={1}  Rows={2}  Result={3}" -f $a.item,$a.quantity,$a.rowCount,$a.result)
    }
    $lines | Set-Content -LiteralPath (Join-Path $EvidenceDirectory 'access-demo.txt') -Encoding utf8
    $review = foreach($sample in @(
        @{id='NBSP';item='CAM';qty=([char]160+'4'+[char]160);expected='Enter a whole number from 1 to 99.'}
        @{id='tab';item='CAM';qty=([char]9+'4'+[char]9);expected='Enter a whole number from 1 to 99.'}
        @{id='non-ASCII item';item=('M'+[char]305+'C');qty='1';expected='Enter a listed item code.'}
        @{id='plain angle-bracket label';item='<camera>';qty='4';expected='Enter a listed item code.'}
    )) {
        $a = Invoke-StockQuery $query $sample.item $sample.qty
        [pscustomobject]@{id=$sample.id;observed=$a.result;pass=($a.rowCount -eq 1 -and $a.result -ceq $sample.expected)}
    }
    $review | ConvertTo-Json -Depth 3 | Set-Content -LiteralPath (Join-Path $EvidenceDirectory 'access-extra.json') -Encoding utf8
    $lines
    Write-Output ("Common cases: {0}/{1} passed | {2:N3} s | catalog unchanged: {3}" -f @($rows | Where-Object pass).Count,$rows.Count,$clock.Elapsed.TotalSeconds,$unchanged)
    if (-not $unchanged -or @($rows | Where-Object { -not $_.pass }).Count -gt 0 -or @($review | Where-Object {-not $_.pass}).Count -gt 0) {
        throw 'One or more checks failed. See the evidence files.'
    }
} finally { $db.Close() }
