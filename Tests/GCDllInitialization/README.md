# Island DLL GC initialization guard

This test checks that a first GC allocation from a DLL global constructor does
not deadlock in Windows loader attach. A paired control delays the DLL's first
allocation until after `LoadLibrary` returns, so it also checks ordinary
first-use initialization outside loader attach.

`build.ps1` requires an explicit `RuntimeRoot` containing
`<architecture>\Island.fx` files, the matching `EBuildPath`, a Windows-target
Clang executable, and the Windows SDK `um` library root. It builds the two
payload DLLs for i386, x86_64, and ARM64EC and native hosts for i386 and x86_64
(or the architectures passed with `-Architectures`). The x64 host also
exercises ARM64EC payloads on Windows on ARM. The Elements projects reference only `gc`,
`rtl`, and the explicitly selected `Island.fx`; they do not use the Delphi SDK
or Delphi support package.

If architecture runtimes are in separate output roots, run `build.ps1` once per
root with the matching `-Architectures` subset and the same `-OutputRoot`, for
example `-Architectures i386` with the i386 runtime root, then
`-Architectures x86_64,arm64ec` with the x64/ARM64EC runtime root.

`test-all.ps1` combines those steps. Pass the two runtime roots and build-tool
paths; it builds both payloads for each target, creates the native hosts, then
runs all six bounded child-process cases.

Run `run.ps1` after building. It launches each case in a separate child process,
checks the actual exit code and all load/call/unload markers, and kills only a
test process that exceeds the timeout. The expected result is exit 0 and
`PROBE_RESULT=1` for both payloads on every requested architecture.
