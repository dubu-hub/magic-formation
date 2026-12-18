param([string]$cue,[string]$take='play')
$ErrorActionPreference='Stop'
$target="$(Split-Path $PSScriptRoot)\work\$take"
$i=(Get-ChildItem "$target\next*.txt").Count+1
$ready = "$target\ready{0:d3}.txt" -f $i
if($cue){
 if(!(Test-Path $ready)){throw 'Still recording.'}
 $next = "$target\next{0:d3}.txt" -f $i
 $cue | Set-Content "$target\incoming.tmp" -Encoding utf8NoBOM
 Move-Item -LiteralPath "$target\incoming.tmp" -Destination $next
 $ready = "$target\ready{0:d3}.txt" -f ($i+1)
 if($env:ASYNCCUE){return};for($k=0;$k -lt 120 -and !(Test-Path $ready);$k++){Start-Sleep -Milliseconds 100; if(!(Get-Process -Id (Get-Content "$target\process.txt") -ErrorAction SilentlyContinue)){break}}
}
Get-Content "$target\errors.log" -Tail 5
Get-Content "$target\marks.tsv" -Tail 7
if(Test-Path $ready){Get-Content $ready} else {Get-Content "$target\engine.log" -Tail 5}

