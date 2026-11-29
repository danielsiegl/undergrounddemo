<#
.SYNOPSIS
    Reduces an underground-cli review to the elements that changed themselves, dropping impacted (inherited) ones and containers whose only change is changed contents.
#>
param(
    [Parameter(Mandatory)][string]$Path
)

$lines = [IO.File]::ReadAllLines($Path)
$out = [Collections.Generic.List[string]]::new()
$section = $null   # lines of the current "## " section: header + items
$kept = 0

function Complete-Section {
    if ($script:section -and $script:kept -gt 0) {
        $script:section[0] = $script:section[0] -replace '\(\d+\)', "($($script:kept))"
        $script:out.AddRange($script:section)
        $script:out.Add('')
    }
    $script:section = $null
    $script:kept = 0
}

$i = 0
while ($i -lt $lines.Length) {
    $line = $lines[$i]
    if ($line -like '## *') {
        Complete-Section
        $section = [Collections.Generic.List[string]]::new()
        $section.Add($line)
        $section.Add('')
        $i++
        continue
    }
    if ($line -match '^- \*\*') {
        $block = @($line)
        while (($i + 1) -lt $lines.Length -and $lines[$i + 1] -like '  - *') { $i++; $block += $lines[$i] }
        $i++
        $status = if ($line -match ' — (.+)$') { $Matches[1] } else { '' }
        $changed = $status -and (@($status -split ', ' | Where-Object { $_ -notin 'inherited change', 'contents changed' }).Count -gt 0)
        if ($changed -and $section) {
            $section.Add($block[0])
            foreach ($b in $block | Select-Object -Skip 1) {
                if ($b -notmatch 'inherited|Inherited') { $section.Add($b) }
            }
            $kept++
        }
        continue
    }
    if ($section) {
        # blank separator lines inside a section are re-added by the item loop
        $i++
        continue
    }
    # header part: title, summary line and table
    if ($line -match '^\d+ added') { $line = $line -replace ',? \d+ with (an inherited|changed contents)( change)?', '' }
    if ($line -like '| *') {
        $cells = $line.Trim('|').Split('|')
        if ($cells.Count -ge 7) { $line = '|' + (($cells | Select-Object -First ($cells.Count - 2)) -join '|') + '|' }
    }
    $out.Add($line)
    $i++
}
Complete-Section
[IO.File]::WriteAllLines($Path, $out)
