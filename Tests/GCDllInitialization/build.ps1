param(
  [Parameter(Mandatory=$true)][string]$RuntimeRoot,
  [Parameter(Mandatory=$true)][string]$EBuildPath,
  [Parameter(Mandatory=$true)][string]$ClangPath,
  [Parameter(Mandatory=$true)][string]$WindowsKitLibRoot,
  [string[]]$Architectures = @('i386', 'x86_64', 'arm64ec'),
  [string]$OutputRoot = (Join-Path $PSScriptRoot 'Bin')
)
$ErrorActionPreference = 'Stop'
$targets = @{
  i386 = @{Host='i386'; Triple='i686-pc-windows-msvc'; Lib='x86'}
  x86_64 = @{Host='x86_64'; Triple='x86_64-pc-windows-msvc'; Lib='x64'}
  arm64ec = @{Host='x86_64'; Triple='x86_64-pc-windows-msvc'; Lib='x64'}
}
$builtHosts = @{}
foreach ($arch in $Architectures) {
  if (!$targets.ContainsKey($arch)) { throw "Unsupported architecture: $arch" }
  $runtimeDir = Join-Path $RuntimeRoot $arch
  $islandFx = Join-Path $runtimeDir 'Island.fx'
  if (!(Test-Path -LiteralPath $islandFx)) { throw "Missing explicit Island reference: $islandFx" }
  $out = Join-Path (Join-Path $OutputRoot 'payloads') $arch
  New-Item -ItemType Directory -Force -Path $out | Out-Null
  foreach ($project in @('AttachAllocation', 'DelayedAllocation')) {
    $projectFile = Join-Path (Join-Path $PSScriptRoot $project) "$project.elements"
    & $EBuildPath $projectFile '--rebuild' '--configuration:Release' "--setting:Architecture=$arch" "--setting:IslandReference=$islandFx" "--setting:AdditionalReferencePaths=$runtimeDir" "--output-folder:$out"
    if ($LASTEXITCODE -ne 0) { throw "EBuild failed for $project ($arch): $LASTEXITCODE" }
  }
  $hostArch = $targets[$arch].Host
  if (!$builtHosts.ContainsKey($hostArch)) {
    $kernel = Join-Path (Join-Path $WindowsKitLibRoot $targets[$arch].Lib) 'kernel32.lib'
    if (!(Test-Path -LiteralPath $kernel)) { throw "Missing Windows SDK import library: $kernel" }
    $hostOut = Join-Path (Join-Path $OutputRoot 'hosts') $hostArch
    New-Item -ItemType Directory -Force -Path $hostOut | Out-Null
    $nativeHost = Join-Path $hostOut 'NativeHost.exe'
    $hostTriple = if ($hostArch -eq 'i386') { 'i686-pc-windows-msvc' } else { 'x86_64-pc-windows-msvc' }
    & $ClangPath "--target=$hostTriple" '-fuse-ld=link' '-O0' '-g' (Join-Path $PSScriptRoot 'NativeHost\NativeHost.c') '-o' $nativeHost $kernel
    if ($LASTEXITCODE -ne 0) { throw "Native host build failed ($hostArch): $LASTEXITCODE" }
    $builtHosts[$hostArch] = $true
  }
  Write-Output "BUILT $arch $out"
}
