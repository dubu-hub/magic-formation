param([string]$Arguments,[string]$Log)
$ErrorActionPreference='Stop'
$cut=Join-Path (Split-Path $PSScriptRoot) 'cut'
$proc=Start-Process -FilePath "$cut\node_modules\.bin\remotion.CMD" -ArgumentList $Arguments -WorkingDirectory $cut -RedirectStandardOutput "$PSScriptRoot\$Log.log" -RedirectStandardError "$PSScriptRoot\$Log-errors.log" -WindowStyle Hidden -PassThru
$proc.Id | Set-Content -LiteralPath "$PSScriptRoot/$Log.pid"
$proc.WaitForExit(); Get-Content -LiteralPath "$PSScriptRoot\$Log-errors.log" -Tail 14; Get-Content -LiteralPath "$PSScriptRoot\$Log.log" -Tail 5
exit $proc.ExitCode
