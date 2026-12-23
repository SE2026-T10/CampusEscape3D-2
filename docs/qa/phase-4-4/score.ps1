param([Parameter(Mandatory)][string]$Csv)
$ErrorActionPreference = 'Stop'
$rows = Import-Csv -LiteralPath $Csv
foreach ($group in ($rows | Group-Object map)) {
    $runs = @($group.Group)
    if (($runs.trial | Sort-Object -Unique).Count -ne $runs.Count) { throw 'Duplicate trial' }
    $scores = foreach ($r in $runs) {
        $seconds = [double]$r.seconds
        if ($r.result -notin 'WIN','FAILED','TIMEOUT' -or $seconds -le 0 -or
            ($r.result -eq 'TIMEOUT' -and $seconds -lt 1200) -or
            $r.catches -notmatch '^[0-9]+$') { throw "Invalid trial $($r.trial)" }
        $base = if ($r.result -eq 'WIN') { [Math]::Min(15.0,$seconds / 80) } else { 75 }
        $base + 25 * [Math]::Min(3,[int]$r.catches) / 3
    }
    $initial = @($runs | Select-Object -First 3)
    $wins = @($initial | Where-Object result -eq WIN)
    $times = $wins | Measure-Object seconds -Minimum -Maximum
    $caught = $initial | Measure-Object catches -Minimum -Maximum
    $extra = ($wins.Count -gt 0 -and $wins.Count -lt 3) -or
        ($times.Maximum - $times.Minimum -gt 300) -or ($caught.Maximum - $caught.Minimum -ge 3)
    $required = if ($extra) { 5 } else { 3 }
    $mean = ($scores | Measure-Object -Average).Average
    $level = if ($runs.Count -lt $required) { 0 } else {
        1 + @(10,25,50,75 | Where-Object { $mean -ge $_ }).Count
    }
    [pscustomobject]@{Map=$group.Name; Runs=$runs.Count; Required=$required; Score=$mean; Difficulty=$level}
}
