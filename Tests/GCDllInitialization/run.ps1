param(
  [string]$BinRoot = (Join-Path $PSScriptRoot 'Bin'),
  [string[]]$Architectures = @('i386', 'x86_64', 'arm64ec'),
  [int]$TimeoutMilliseconds = 15000
)
$ErrorActionPreference = 'Stop'
foreach ($arch in $Architectures) {
  $hostArch = if ($arch -eq 'i386') { 'i386' } else { 'x86_64' }
  $nativeHost = Join-Path (Join-Path (Join-Path $BinRoot 'hosts') $hostArch) 'NativeHost.exe'
  if (!(Test-Path -LiteralPath $nativeHost)) { throw "Missing native host: $nativeHost" }
  $payloadRoot = Join-Path (Join-Path $BinRoot 'payloads') $arch
  $payloadDir = Join-Path $payloadRoot (Join-Path 'Windows' $arch)
  foreach ($case in @(
    @{Name='AttachAllocation'; Success='PROBE_RESULT=1'},
    @{Name='DelayedAllocation'; Success='PROBE_RESULT=1'}
  )) {
    $dll = Join-Path $payloadDir "$($case.Name).dll"
    if (!(Test-Path -LiteralPath $dll)) { throw "Missing payload: $dll" }
    $start = New-Object System.Diagnostics.ProcessStartInfo
    $start.FileName = $nativeHost
    $start.WorkingDirectory = $payloadDir
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    $start.Arguments = '"' + $dll + '"'
    $child = [System.Diagnostics.Process]::Start($start)
    $stdoutTask = $child.StandardOutput.ReadToEndAsync()
    $stderrTask = $child.StandardError.ReadToEndAsync()
    $completed = $child.WaitForExit($TimeoutMilliseconds)
    if (!$completed) {
      $child.Kill()
      $child.WaitForExit()
    }
    $exitCode = $child.ExitCode
    $stdout = $stdoutTask.GetAwaiter().GetResult()
    $stderr = $stderrTask.GetAwaiter().GetResult()
    Write-Output "CASE $arch/$($case.Name) completed=$completed exit=$exitCode"
    if ($stdout) { Write-Output $stdout.TrimEnd() }
    if ($stderr) { Write-Output $stderr.TrimEnd() }
    if (!$completed) { throw "Timed out; killed test process $($child.Id) for $arch/$($case.Name)" }
    if ($exitCode -ne 0) { throw "Unexpected exit $exitCode for $arch/$($case.Name)" }
    $actualLines = @($stdout -split "`r?`n" | Where-Object { $_.Length -gt 0 })
    $expectedLines = @('BEFORE_LOAD', 'AFTER_LOAD', $case.Success, 'BEFORE_UNLOAD', 'AFTER_UNLOAD')
    if (($actualLines -join "`n") -ne ($expectedLines -join "`n")) {
      throw "Unexpected output lines for $arch/$($case.Name): $($actualLines -join ', ')"
    }
  }
}
Write-Output 'PASS: all DLL initialization cases completed on requested architectures'
