param()

# Waits until stop.flag exists, then exits so `firebase emulators:exec`
# shuts the emulator down gracefully and runs --export-on-exit.
$flag = Join-Path (Get-Location) 'stop.flag'
$deadline = (Get-Date).AddHours(12)
Write-Output "[driver] waiting for stop.flag ($flag)"
while (-not (Test-Path $flag)) {
  if ((Get-Date) -gt $deadline) {
    Write-Output '[driver] timed out waiting for stop.flag'
    exit 1
  }
  Start-Sleep -Seconds 5
}
Write-Output '[driver] stop.flag found - shutting down emulator so data is exported'
exit 0
