// Positive guard: a native process must load, call, and unload each Island DLL within a bounded subprocess test.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <stdio.h>

typedef int (__stdcall *probe_fn)(void);

static FARPROC find_probe(HMODULE module) {
  FARPROC proc = GetProcAddress(module, "_DllInitializationProbe@0");
  if (proc == NULL) proc = GetProcAddress(module, "DllInitializationProbe");
  return proc;
}

int main(int argc, char **argv) {
  if (argc != 2) {
    fprintf(stderr, "usage: NativeHost.exe <payload.dll>\n");
    return 2;
  }
  SetErrorMode(SEM_FAILCRITICALERRORS | SEM_NOOPENFILEERRORBOX);
  puts("BEFORE_LOAD");
  fflush(stdout);
  HMODULE module = LoadLibraryA(argv[1]);
  if (module == NULL) {
    fprintf(stderr, "LOAD_FAILED error=%lu\n", GetLastError());
    return 10;
  }
  puts("AFTER_LOAD");
  fflush(stdout);
  probe_fn probe = (probe_fn)find_probe(module);
  if (probe == NULL) {
    fprintf(stderr, "EXPORT_FAILED error=%lu\n", GetLastError());
    return 11;
  }
  int result = probe();
  printf("PROBE_RESULT=%d\n", result);
  fflush(stdout);
  if (result != 1) return 12;
  puts("BEFORE_UNLOAD");
  fflush(stdout);
  if (!FreeLibrary(module)) {
    fprintf(stderr, "UNLOAD_FAILED error=%lu\n", GetLastError());
    return 13;
  }
  puts("AFTER_UNLOAD");
  return 0;
}
