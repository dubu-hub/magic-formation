$root=$PSScriptRoot
$w="$root\work"; $cut="$root\cut"
$final=Join-Path (Split-Path $root) 'output\宣传片'
$py=((Get-Command node.exe).Source|Split-Path|Split-Path|Split-Path)+'\python\python.exe'
$env:PYTHONPATH="$w\pylib"; $env:PYTHONUTF8='1'
$ff=(Get-ChildItem "$w\pylib\imageio_ffmpeg\binaries\*.exe" |select -First 1).FullName
$fp=(Get-ChildItem "$cut\node_modules\.pnpm\@remotion+compositor-win*" -Recurse -Filter ffprobe.exe | select -First 1).FullName
