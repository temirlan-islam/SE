param(
    [string]$Destination = (Join-Path $PSScriptRoot 'EquipmentStock.accdb')
)
$ErrorActionPreference = 'Stop'
$targetFile = [IO.Path]::GetFullPath($Destination)
if (Test-Path -LiteralPath $targetFile) { throw "Choose an unused destination. The database already exists." }
$temporaryFile = Join-Path ([IO.Path]::GetDirectoryName($targetFile)) ([guid]::NewGuid().ToString() + '.accdb')
$engine = New-Object -ComObject DAO.DBEngine.120
$database = $null
try {
    $database = $engine.CreateDatabase($temporaryFile, ';LANGID=0x0409;CP=1252;COUNTRY=0', 128)
    $database.Execute('CREATE TABLE Equipment (ItemCode TEXT(3) CONSTRAINT PK_Equipment PRIMARY KEY, ItemName TEXT(60), OnHand LONG)', 128)
    $database.Execute('CREATE TABLE InputRow (RowID LONG CONSTRAINT PK_InputRow PRIMARY KEY)', 128)
    $database.Execute('INSERT INTO InputRow (RowID) VALUES (1)', 128)
    $stockField = $database.TableDefs.Item('Equipment').Fields.Item('OnHand')
    $stockField.ValidationRule = 'Is Null Or >= 0'
    $stockField.ValidationText = 'Use a nonnegative stock count or leave it empty.'
    $rows = $database.OpenRecordset('Equipment', 2)
    try {
        foreach ($item in (Import-Csv (Join-Path $PSScriptRoot '..\baseline\catalog.csv'))) {
            $rows.AddNew()
            $rows.Fields.Item('ItemCode').Value = $item.code
            $rows.Fields.Item('ItemName').Value = $item.item
            if ($item.on_hand -ne '') { $rows.Fields.Item('OnHand').Value = [int]$item.on_hand }
            $rows.Update()
        }
    } finally { $rows.Close() }

    $queries = [ordered]@{}
    $queries['01 Request inputs'] = @'
PARAMETERS [Enter item code] Text (255), [Enter quantity] Text (255);
SELECT Trim([Enter item code] & "") AS ItemText, Trim([Enter quantity] & "") AS QtyText
FROM InputRow WHERE InputRow.RowID = 1;
'@
    $queries['02 Validate request'] = @'
SELECT UCase(r.ItemText) AS RequestedCode, r.QtyText,
 (Len(r.ItemText)=3
  And InStr(1,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz",Mid(r.ItemText,1,1),0)>0
  And InStr(1,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz",Mid(r.ItemText,2,1),0)>0
  And InStr(1,"ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz",Mid(r.ItemText,3,1),0)>0) AS CodeOK,
 (Len(r.QtyText) Between 1 And 2
  And InStr(1,"123456789",Left(r.QtyText,1),0)>0
  And (Len(r.QtyText)=1 Or InStr(1,"0123456789",Mid(r.QtyText,2,1),0)>0)) AS QtyOK
FROM [01 Request inputs] AS r;
'@
    $queries['03 Look up stock'] = @'
PARAMETERS [Enter item code] Text (255);
SELECT Count(e.ItemCode) AS MatchesFound, Max(e.OnHand) AS StockCount
FROM Equipment AS e WHERE StrComp(e.ItemCode,UCase(Trim([Enter item code] & "")),0)=0;
'@
    $queries['04 Calculate balance'] = @'
SELECT v.RequestedCode, v.QtyText, v.QtyOK,
 (v.CodeOK And s.MatchesFound=1) AS Listed,
 (IIf(s.StockCount<0,Null,s.StockCount) - Val(IIf(v.QtyOK,v.QtyText,"0"))) AS Balance
FROM [02 Validate request] AS v, [03 Look up stock] AS s;
'@
    $queries['Check stock'] = @'
SELECT m.RequestedCode AS [Item], m.QtyText AS Quantity,
 IIf(Not m.Listed,"Enter a listed item code.",
   IIf(Not m.QtyOK,"Enter a whole number from 1 to 99.",
     IIf(m.Balance Is Null,"Stock unavailable. Check with the desk.",
       IIf(m.Balance<0,"Short by " & Abs(m.Balance) & ".","Available. " & m.Balance & " left.")))) AS [Result]
FROM [04 Calculate balance] AS m;
'@
    foreach ($entry in $queries.GetEnumerator()) {
        $savedQuery = $database.CreateQueryDef($entry.Key, $entry.Value)
        $savedQuery.Close()
    }
    $front = $database.QueryDefs.Item('Check stock')
    foreach ($entry in @{Item=1500; Quantity=1300; Result=5800}.GetEnumerator()) {
        $field = $front.Fields.Item($entry.Key)
        $field.Properties.Append($field.CreateProperty('ColumnWidth', 3, [int16]$entry.Value))
    }
    $front.Close()
    $database.Close()
    $database = $null
    Move-Item -LiteralPath $temporaryFile -Destination $targetFile
    Write-Output "Created $([IO.Path]::GetFileName($targetFile)) with five native saved queries."
} finally {
    if ($null -ne $database) { $database.Close() }
    if (Test-Path -LiteralPath $temporaryFile) { Remove-Item -LiteralPath $temporaryFile }
}
