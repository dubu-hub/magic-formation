$ErrorActionPreference='Stop'
$env:APPDATA="$PSScriptRoot\save"
$exe="$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64_console.exe"
$proc=Start-Process -FilePath $exe -ArgumentList "--windowed --position 5000,80 --resolution 2304x1296 --disable-vsync --audio-driver Dummy --fixed-fps 30 --write-movie `"$PSScriptRoot\take.avi`" --script res://movie.gd -- `"$PSScriptRoot`"" -WorkingDirectory "$PSScriptRoot\game" -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot\movie.log" -RedirectStandardError "$PSScriptRoot\movie-errors.log" -PassThru
$proc.Id | Set-Content -LiteralPath "$PSScriptRoot/movie.pid"
$proc.WaitForExit(); Get-Content -LiteralPath "$PSScriptRoot\movie-errors.log" -Tail 10;Get-Content -LiteralPath "$PSScriptRoot\movie.log" -Tail 6

