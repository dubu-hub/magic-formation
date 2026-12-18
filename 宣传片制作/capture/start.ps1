param([string]$take="play")
$ErrorActionPreference='Stop'
$d=Split-Path $PSScriptRoot
$g="$d\work\game"
$target="$d\work\$take"
if(Test-Path $target){throw 'Take exists. Use a fresh name.'}
New-Item -ItemType Directory -Path $target | Out-Null
Copy-Item -LiteralPath "$PSScriptRoot\record.gd" -Destination "$g\record.gd" -Force
$env:APPDATA="$d\work\userdata"
New-Item -ItemType Directory -Path $env:APPDATA -Force | Out-Null
$exe="$env:USERPROFILE\Downloads\Godot_v4.7.2-stable_win64_console.exe"
$proc=Start-Process -FilePath $exe -ArgumentList "--windowed --position 5000,80 --resolution 1920x1080 --disable-vsync --audio-driver Dummy --fixed-fps 30 --write-movie `"$target\take.avi`" --script res://record.gd -- `"$target`"" -WindowStyle Hidden -WorkingDirectory $g -RedirectStandardOutput "$target\engine.log" -RedirectStandardError "$target\errors.log" -PassThru
$proc.Id | Set-Content "$target\process.txt"
Start-Sleep -Seconds 2
Get-Content "$target\*.log"; if(Test-Path "$target\ready001.txt"){Get-Content "$target\ready001.txt"}
