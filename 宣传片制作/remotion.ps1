param([Parameter(Mandatory=$true)][string]$arguments,[string]$log='render')
$work="$PSScriptRoot\work"
$process=Start-Process -FilePath "$PSScriptRoot\cut\node_modules\.bin\remotion.CMD" -ArgumentList $arguments -WorkingDirectory "$PSScriptRoot\cut" -RedirectStandardOutput "$work\$log.log" -RedirectStandardError "$work\$log-errors.log" -WindowStyle Hidden -PassThru
$process.Id | Set-Content "$work\$log.pid"
Write-Output $process.Id
