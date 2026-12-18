$ErrorActionPreference='Stop'
$env:APPDATA="$PSScriptRoot\save"
$exe="$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64_console.exe"
$proc=Start-Process -FilePath $exe -ArgumentList "--windowed --position 5000,80 --resolution 2560x1440 --disable-vsync --audio-driver Dummy --fixed-fps 30 --script res://shoot.gd -- `"$PSScriptRoot`"" -WorkingDirectory "$PSScriptRoot\game" -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot\shoot.log" -RedirectStandardError "$PSScriptRoot\shoot-errors.log" -PassThru
$proc.Id | Set-Content -LiteralPath "$PSScriptRoot/shoot.pid"
$proc.WaitForExit(); Get-Content -LiteralPath "$PSScriptRoot\shoot-errors.log" -Tail 10;Get-Content -LiteralPath "$PSScriptRoot\shoot.log" -Tail 6
