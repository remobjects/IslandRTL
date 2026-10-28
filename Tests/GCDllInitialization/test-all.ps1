param(
  [Parameter(Mandatory=$true)][string]$RuntimeI386Root,
  [Parameter(Mandatory=$true)][string]$RuntimeX64Arm64EcRoot,
  [Parameter(Mandatory=$true)][string]$EBuildPath,
  [Parameter(Mandatory=$true)][string]$ClangPath,
  [Parameter(Mandatory=$true)][string]$WindowsKitLibRoot,
  [string]$OutputRoot = (Join-Path $PSScriptRoot 'Bin'),
  [int]$TimeoutMilliseconds = 15000
)
$ErrorActionPreference = 'Stop'
$build = Join-Path $PSScriptRoot 'build.ps1'
& $build -RuntimeRoot $RuntimeI386Root -EBuildPath $EBuildPath -ClangPath $ClangPath -WindowsKitLibRoot $WindowsKitLibRoot -Architectures @('i386') -OutputRoot $OutputRoot
& $build -RuntimeRoot $RuntimeX64Arm64EcRoot -EBuildPath $EBuildPath -ClangPath $ClangPath -WindowsKitLibRoot $WindowsKitLibRoot -Architectures @('x86_64', 'arm64ec') -OutputRoot $OutputRoot
& (Join-Path $PSScriptRoot 'run.ps1') -BinRoot $OutputRoot -Architectures @('i386', 'x86_64', 'arm64ec') -TimeoutMilliseconds $TimeoutMilliseconds
