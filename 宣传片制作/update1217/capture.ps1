$ErrorActionPreference='Stop'
$env:APPDATA="$PSScriptRoot\save"
$exe="$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64_console.exe"
$proc=Start-Process -FilePath $exe -ArgumentList "--windowed --position 5000,80 --resolution 512x288 --disable-vsync --audio-driver Dummy --fixed-fps 30 --script res://capture.gd -- `"$PSScriptRoot`"" -WorkingDirectory "$PSScriptRoot\game" -WindowStyle Hidden -RedirectStandardOutput "$PSScriptRoot\capture.log" -RedirectStandardError "$PSScriptRoot\capture-errors.log" -PassThru
$proc.Id | Set-Content -LiteralPath "$PSScriptRoot/capture.pid"
$proc.WaitForExit(); Get-Content -LiteralPath "$PSScriptRoot\capture-errors.log" -Tail 10;Get-Content -LiteralPath "$PSScriptRoot\capture.log" -Tail 6

