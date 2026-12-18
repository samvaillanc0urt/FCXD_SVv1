# fcxd_activity_maps.ps1 -- FCXD_SVv1: the experiment's activity-map PDF (v1.6.9).
#
# Sam (2026-11-19): "the activity map .pdf document for this experiment that put all the activity maps into a single
# document next to each other so i can scan them all at once. i want the app to make this document too and put it in the
# experiment folder. it would be great if each row was a different experiment day and each column is an animal ... keep
# updating the same pdf document so that when a new map is ready after the experiment session it gets added to the row.
# then the next day when i start a new day, a new row is created". Picks: the map WITH its info bars; "the size of a
# regular piece of paper portrait orientation. so if it cant fit then size them down. but when i zoom in to look, the
# resolution has to be just as good as the original"; two runs of an animal on one day = the latest + a note.
# Mock-up: Graphics\Explainers - FCXD QuickTrack\v169_activity_maps_pdf_mockup.pdf.
#
# Run by fcxd_job.ps1 after each session's map step:
#   & fcxd_activity_maps.ps1 -ExpDir <Record to> -OutPdf <file> [-Title <text>] [-Ffmpeg <ffmpeg.exe>]
# Returns an object: ok, nMaps, nDays, nAnimals, why.
#
# What it does:
#   - every <ExpDir>\<Day folder>\<session>\quicktrack\*_track_freezing_map.png. The Experiment ID is the map's name up
#     to "_camera_"; it is read like fcxd_parse_id.m (subject, sham / tms group, Day). Test runs (test1, ...) and maps
#     whose ID has no Day are left out. Animals "Fib.PMA_1" and "Fib.PMA_01" are the same animal.
#   - one page, US letter portrait (612 x 792 pt): a row per Day (Hab, then Train, then Retr, by number), a column per
#     animal (with its group under the name, tms blue, sham grey). Cells shrink to fit the page.
#   - each map goes into the PDF as its own PNG data (the compressed rows, untouched), so zooming in shows every pixel
#     of the original. A PNG that isn't plain 8-bit RGB is first copied to that form by ffmpeg.
#   - written to a temporary name, then put in place of the old PDF. A PDF open in a viewer that locks it is not
#     replaced: ok = false, why says so (the next session tries again).
#
# SV, November 19, 2026: I added this file.
param(
    [Parameter(Mandatory = $true)][string]$ExpDir,
    [Parameter(Mandatory = $true)][string]$OutPdf,
    [string]$Title = '',
    [string]$Ffmpeg = ''
)
$ErrorActionPreference = 'Stop'

function New-Result($ok, $why) { [pscustomobject]@{ ok = $ok; nMaps = 0; nDays = 0; nAnimals = 0; why = $why } }

function Read-Id([string]$id) {
    # fcxd_parse_id.m's rules: the Day = the first token like HabD1 / TrainD2 / Retr (+ s1/s2); the group = the last
    # sham / tms token before it; the subject = everything before the group (or the Day)
    $r = [ordered]@{ ok = $false; subject = ''; group = ''; day = '' }
    # SV, December 14, 2026: I changed
    # if ($id -match '^(?i)test\d*$') { return $r }
    # to this (fcxd_parse_id.m's v1.7.7 rule: test1_<the real ID> is a test run too; Sam on the SDIG activity maps PDF:
    # "the test_ activity maps should not make it in here"):
    if ($id -match '^(?i)test\d*($|_)') { return $r }
    #
    $tok = $id -split '_'
    $di = -1
    for ($k = 0; $k -lt $tok.Count; $k++) {
        if ($tok[$k] -match '^(?i)(HabD\d+|TrainD\d+|Retr(D\d+)?)(s\d+)?$') { $di = $k; break }
    }
    if ($di -lt 1) { return $r }
    $day = $tok[$di]; $day = $day.Substring(0, 1).ToUpper() + $day.Substring(1)
    $se = $di - 1
    for ($k = $di - 1; $k -ge 0; $k--) {
        if ($tok[$k] -match '^(?i)(sham|tms)$') { $r.group = $tok[$k].ToLower(); $se = $k - 1; break }
    }
    if ($se -lt 0) { return $r }
    $subj = ($tok[0..$se] -join '_')
    # "Fib.PMA_1" = "Fib.PMA_01": a number at the end, two digits at least
    if ($subj -match '^(.*_)0*(\d+)$') { $subj = $Matches[1] + ('{0:D2}' -f [int]$Matches[2]) }
    $r.ok = $true; $r.subject = $subj; $r.day = $day
    return $r
}

function Get-DayKey([string]$d) {
    $k = 3; $dl = $d.ToLower()
    if ($dl.StartsWith('hab')) { $k = 0 } elseif ($dl.StartsWith('train')) { $k = 1 } elseif ($dl.StartsWith('retr')) { $k = 2 }
    $n = 0; if ($d -match '(\d+)') { $n = [int]$Matches[1] }
    $s = 0; if ($d -match '(?i)s(\d+)$') { $s = [int]$Matches[1] }
    return ('{0}{1:D3}{2:D2}' -f $k, $n, $s)
}

function Get-U32BE([byte[]]$b, [int]$i) { return ([uint32]$b[$i] -shl 24) -bor ([uint32]$b[$i + 1] -shl 16) -bor ([uint32]$b[$i + 2] -shl 8) -bor [uint32]$b[$i + 3] }

function Read-Png([string]$path) {
    # width, height and the concatenated IDAT data of a plain 8-bit RGB, non-interlaced PNG; $null otherwise
    $b = [System.IO.File]::ReadAllBytes($path)
    if ($b.Length -lt 33 -or $b[1] -ne 0x50 -or $b[2] -ne 0x4E -or $b[3] -ne 0x47) { return $null }
    $i = 8; $w = 0; $h = 0; $ok = $false
    $ms = New-Object System.IO.MemoryStream
    while ($i + 8 -le $b.Length) {
        $len = [int](Get-U32BE $b $i)
        $type = [System.Text.Encoding]::ASCII.GetString($b, $i + 4, 4)
        $d0 = $i + 8
        if ($type -eq 'IHDR') {
            $w = [int](Get-U32BE $b $d0); $h = [int](Get-U32BE $b ($d0 + 4))
            $ok = ($b[$d0 + 8] -eq 8 -and $b[$d0 + 9] -eq 2 -and $b[$d0 + 12] -eq 0)   # 8 bit, RGB, not interlaced
            if (-not $ok) { return $null }
        } elseif ($type -eq 'IDAT') {
            $ms.Write($b, $d0, $len)
        } elseif ($type -eq 'IEND') { break }
        $i = $d0 + $len + 4
    }
    if (-not $ok -or $ms.Length -eq 0) { return $null }
    return [pscustomobject]@{ w = $w; h = $h; data = $ms.ToArray() }
}

function Esc([string]$s) { return $s.Replace('\', '\\').Replace('(', '\(').Replace(')', '\)') }

try {
    if (-not (Test-Path -LiteralPath $ExpDir)) { return (New-Result $false 'the experiment folder is not there') }
    if (-not $Title) { $Title = (Split-Path $ExpDir -Leaf) + ' activity maps' }
    # ---------------------------------------------------------------- the maps
    $cells = @{}          # "<day>|<animal>" -> list of @{ stamp; path }
    $groups = @{}         # animal -> group
    $maps = @(Get-ChildItem -LiteralPath $ExpDir -Directory | ForEach-Object {
        Get-ChildItem -LiteralPath $_.FullName -Directory -ErrorAction SilentlyContinue | ForEach-Object {
            $q = Join-Path $_.FullName 'QuickTrack'   # SV, November 20, 2026: I changed 'quicktrack' to 'QuickTrack' (v1.7.1; old lowercase folders match too)
            if (Test-Path -LiteralPath $q) { Get-ChildItem -LiteralPath $q -File -Filter '*_track_freezing_map.png' }
        }
    })
    foreach ($m in $maps) {
        $k = $m.Name.IndexOf('_camera_')
        if ($k -lt 1) { continue }
        $I = Read-Id ($m.Name.Substring(0, $k))
        if (-not $I.ok) { continue }
        $stamp = ''; if ($m.Name -match '_camera_(\d{4}-\d\d-\d\d_\d\d-\d\d-\d\d)') { $stamp = $Matches[1] }
        $key = $I.day + '|' + $I.subject
        if (-not $cells.ContainsKey($key)) { $cells[$key] = New-Object System.Collections.ArrayList }
        [void]$cells[$key].Add([pscustomobject]@{ stamp = $stamp; path = $m.FullName })
        if ($I.group -and -not $groups.ContainsKey($I.subject)) { $groups[$I.subject] = $I.group }
    }
    if ($cells.Count -eq 0) { return (New-Result $false 'no QuickTrack maps in the experiment yet') }
    $days = @($cells.Keys | ForEach-Object { ($_ -split '\|')[0] } | Sort-Object -Unique | Sort-Object { Get-DayKey $_ })
    $animals = @($cells.Keys | ForEach-Object { ($_ -split '\|', 2)[1] } | Sort-Object -Unique)
    # ---------------------------------------------------------------- the pictures (the latest run of each cell)
    $pics = @{}; $notes = @{}; $maxAsp = 0.0
    foreach ($key in $cells.Keys) {
        $runs = @($cells[$key] | Sort-Object stamp)
        $p = $runs[-1].path
        $png = Read-Png $p
        if ($null -eq $png -and $Ffmpeg -and (Test-Path -LiteralPath $Ffmpeg)) {
            $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ('fcxd_map_' + [guid]::NewGuid().ToString('N') + '.png')
            & $Ffmpeg -v error -y -i $p -pix_fmt rgb24 $tmp 2>$null | Out-Null
            if (Test-Path -LiteralPath $tmp) { $png = Read-Png $tmp; Remove-Item -LiteralPath $tmp -Force }
        }
        if ($null -eq $png) { continue }
        $pics[$key] = $png
        if ($runs.Count -gt 1) { $notes[$key] = ('{0} runs, latest shown' -f $runs.Count) }
        $maxAsp = [Math]::Max($maxAsp, $png.h / $png.w)
    }
    if ($pics.Count -eq 0) { return (New-Result $false 'no map could be read') }
    # ---------------------------------------------------------------- the page (pt; PDF y is from the bottom)
    $W = 612.0; $H = 792.0; $mx = 24.0; $top = 62.0; $labW = 46.0; $gap = 4.0; $noteH = 7.0; $rowGap = 5.0; $headH = 16.0
    $nA = $animals.Count; $nD = $days.Count
    $cw = ($W - 2 * $mx - $labW - ($nA - 1) * $gap) / $nA
    $avail = $H - $top - $headH - $mx
    $cwFit = ($avail / $nD - $noteH - $rowGap) / $maxAsp
    if ($cwFit -lt $cw) { $cw = $cwFit }
    $ch = $cw * $maxAsp; $rowH = $ch + $noteH + $rowGap
    $c = New-Object System.Text.StringBuilder
    $txt = {
        param($x, $y, $size, $font, $rgb, $s)
        [void]$c.AppendFormat([Globalization.CultureInfo]::InvariantCulture,
            "BT /{0} {1:0.##} Tf {2:0.###} {3:0.###} {4:0.###} rg {5:0.##} {6:0.##} Td ({7}) Tj ET`n",
            $font, $size, $rgb[0], $rgb[1], $rgb[2], $x, $y, (Esc $s))
    }
    $grey = @(0.40, 0.40, 0.40)
    & $txt $mx ($H - 34) 15 'F2' @(0.1, 0.1, 0.1) $Title
    & $txt $mx ($H - 48) 7 'F1' $grey (('QuickTrack track + freezing maps: a row per day, a column per animal. {0} maps. Updated ' -f $pics.Count) +
        (Get-Date -Format 'yyyy-MM-dd HH:mm') + '.')
    # column heads: the animal, its group under it
    for ($j = 0; $j -lt $nA; $j++) {
        $a = $animals[$j]; $x = $mx + $labW + $j * ($cw + $gap)
        $fs = [Math]::Min(7.0, $cw / [Math]::Max(1, 0.56 * $a.Length))
        $tw = 0.56 * $fs * $a.Length
        & $txt ($x + [Math]::Max(0, ($cw - $tw) / 2)) ($H - $top - 7) $fs 'F2' @(0.1, 0.1, 0.1) $a
        if ($groups.ContainsKey($a)) {
            $g = $groups[$a]; $gc = $grey; if ($g -eq 'tms') { $gc = @(0.23, 0.47, 0.75) }
            $gs = [Math]::Min(6.0, $fs); $gw = 0.56 * $gs * $g.Length
            & $txt ($x + [Math]::Max(0, ($cw - $gw) / 2)) ($H - $top - 14) $gs 'F1' $gc $g
        }
    }
    # rows
    $imgs = New-Object System.Collections.ArrayList     # the image objects, in order
    for ($i = 0; $i -lt $nD; $i++) {
        $d = $days[$i]; $yTop = $H - $top - $headH - $i * $rowH
        & $txt $mx ($yTop - $ch / 2 - 3) 8 'F2' @(0.1, 0.1, 0.1) $d
        for ($j = 0; $j -lt $nA; $j++) {
            $key = $d + '|' + $animals[$j]; $x = $mx + $labW + $j * ($cw + $gap)
            if ($pics.ContainsKey($key)) {
                $p = $pics[$key]; $ih = $cw * $p.h / $p.w
                [void]$imgs.Add($p); $n = $imgs.Count
                [void]$c.AppendFormat([Globalization.CultureInfo]::InvariantCulture,
                    "q {0:0.###} 0 0 {1:0.###} {2:0.###} {3:0.###} cm /Im{4} Do Q`n", $cw, $ih, $x, ($yTop - $ih), $n)
                if ($notes.ContainsKey($key)) { & $txt $x ($yTop - $ch - 5) 4.5 'F1' @(0.75, 0.30, 0.10) $notes[$key] }
            } else {
                # a cell still to come (the day's next sessions): a thin light outline
                [void]$c.AppendFormat([Globalization.CultureInfo]::InvariantCulture,
                    "q 0.85 0.85 0.85 RG 0.4 w {0:0.###} {1:0.###} {2:0.###} {3:0.###} re S Q`n", $x, ($yTop - $ch), $cw, $ch)
            }
        }
    }
    # ---------------------------------------------------------------- the file
    $tmpPdf = $OutPdf + '.tmp'
    $fs2 = [System.IO.File]::Create($tmpPdf)
    try {
        $offs = New-Object System.Collections.Generic.List[long]
        $enc = [System.Text.Encoding]::GetEncoding(28591)   # Latin-1: one byte per character
        $put = { param($s) $bb = $enc.GetBytes($s); $fs2.Write($bb, 0, $bb.Length) }
        $obj = { param($s) $offs.Add($fs2.Position); & $put $s }
        & $put "%PDF-1.4`n%" ; $fs2.Write([byte[]](0xE2, 0xE3, 0xCF, 0xD3, 0x0A), 0, 5)
        $nI = $imgs.Count
        $xo = (1..$nI | ForEach-Object { "/Im$_ $($_ + 6) 0 R" }) -join ' '
        & $obj "1 0 obj << /Type /Catalog /Pages 2 0 R >> endobj`n"
        & $obj "2 0 obj << /Type /Pages /Kids [3 0 R] /Count 1 >> endobj`n"
        & $obj ("3 0 obj << /Type /Page /Parent 2 0 R /MediaBox [0 0 612 792] /Contents 6 0 R " +
            "/Resources << /Font << /F1 4 0 R /F2 5 0 R >> /XObject << $xo >> >> >> endobj`n")
        & $obj "4 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica /Encoding /WinAnsiEncoding >> endobj`n"
        & $obj "5 0 obj << /Type /Font /Subtype /Type1 /BaseFont /Helvetica-Bold /Encoding /WinAnsiEncoding >> endobj`n"
        $cb = $enc.GetBytes($c.ToString())
        & $obj "6 0 obj << /Length $($cb.Length) >> stream`n"; $fs2.Write($cb, 0, $cb.Length); & $put "`nendstream endobj`n"
        for ($k = 0; $k -lt $nI; $k++) {
            $p = $imgs[$k]
            & $obj ("$($k + 7) 0 obj << /Type /XObject /Subtype /Image /Width $($p.w) /Height $($p.h) /ColorSpace /DeviceRGB " +
                "/BitsPerComponent 8 /Filter /FlateDecode /DecodeParms << /Predictor 15 /Colors 3 /BitsPerComponent 8 " +
                "/Columns $($p.w) >> /Length $($p.data.Length) >> stream`n")
            $fs2.Write($p.data, 0, $p.data.Length); & $put "`nendstream endobj`n"
        }
        $xref = $fs2.Position
        $sb = New-Object System.Text.StringBuilder
        [void]$sb.Append("xref`n0 $($offs.Count + 1)`n0000000000 65535 f `n")
        foreach ($o in $offs) { [void]$sb.Append(("{0:D10} 00000 n `n" -f $o)) }   # (20 bytes each: double quotes, so `n is a newline)
        [void]$sb.Append("trailer << /Size $($offs.Count + 1) /Root 1 0 R >>`nstartxref`n$xref`n%%EOF`n")
        & $put $sb.ToString()
    } finally { $fs2.Dispose() }
    try {
        Move-Item -LiteralPath $tmpPdf -Destination $OutPdf -Force
    } catch {
        Remove-Item -LiteralPath $tmpPdf -Force -ErrorAction SilentlyContinue
        return (New-Result $false 'the PDF is open in another program (close it; the next session updates it)')
    }
    $r = New-Result $true ''
    $r.nMaps = $imgs.Count; $r.nDays = $nD; $r.nAnimals = $nA
    return $r
} catch {
    return (New-Result $false $_.Exception.Message)
}
