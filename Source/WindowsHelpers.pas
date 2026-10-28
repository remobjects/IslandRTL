namespace RemObjects.Elements.System;

interface

type
  FILEHANDLE = GCHandle;
  BeginThreadFunc = public procedure(aVal: ^Void);

  VersionResourceAttribute = public class(Attribute)
  public
    property Copyright: String;
    property Description: String;
    property FileVersion: String;
    property CompanyName: String;
    property ProductName: String;
    property LegalTrademarks: String;
    property Title: String;
    property Version: String;
  end;

  atexitfunc = public procedure();

  atexitrec = record
  public
    func: atexitfunc;
    next: ^atexitrec;
    moduleHandle: rtl.HMODULE;
  end;

  {$IFDEF _WIN64}
  DeferredCallerContext = record
    StackPointer: NativeInt;
    FramePointer: NativeInt;
    InstructionPointer: NativeInt;
  end;
  {$ENDIF}

  {$IF ARM64 or ARM64EC}
  StackProbe = assembly static class
  public
    [SymbolName({$IF ARM64EC}'__chkstk_arm64ec'{$ELSE}'__chkstk'{$ENDIF}), Naked, DisableOptimizations, DisableInliningAttribute, Used]
    class method _chkstk;
  end;
  {$ENDIF}

  {$IFDEF ARM64}
  // Memory helpers accept arbitrary byte alignment, including overlapping moves.
  [Packed]
  MemoryBlock = assembly record
  public
    First, Second: UInt64;
  end;
  {$ENDIF}

  ExternalCalls = public static class
  private

    class var atexitlist: ^atexitrec; assembly;
    class var fAtexitLock: Integer; private;
    class var processheap: rtl.HANDLE;
    class var fModuleHandle: rtl.HMODULE; assembly;
    class var fMainThreadID: rtl.DWORD; assembly;
    {$IFDEF _WIN64}
    [ThreadLocal]
    class var fCatchHandler: NativeInt;
    [ThreadLocal]
    class var fCatchFrame: NativeInt;
    {$IF ARM64}
    [ThreadLocal]
    class var fCatchNonVolatileRegisters: array[0..18] of UInt64;
    {$ENDIF}
    [ThreadLocal]
    class var fCatchEstablisherFrame: UInt64;
    [ThreadLocal]
    class var fCatchReturnAddress: NativeInt;
    [ThreadLocal]
    class var fCatchReturnStack: NativeInt;
    [ThreadLocal]
    class var fCatchImageBase: NativeInt;
    [ThreadLocal]
    class var fCatchHandlerData: NativeInt;
    [ThreadLocal]
    class var fCatchRaiseAddress: NativeInt;
    [ThreadLocal]
    class var fCatchException: Object;
    [ThreadLocal]
    class var fDeferredException: Object;
    [ThreadLocal]
    class var fCatchActive: Boolean;
    [ThreadLocal]
    class var fDeferredRaise: Boolean;
    [ThreadLocal]
    class var fDeferredCallerContext: DeferredCallerContext;
    [ThreadLocal]
    class var fSkipCatchFrame: UInt64;
    {$IF ARM64EC}
    [ThreadLocal]
    class var fForeignCatchRecord: rtl.EXCEPTION_RECORD;
    [ThreadLocal]
    class var fCatchBasePointer: NativeInt;
    [ThreadLocal]
    class var fForeignCatchCode: UInt64;
    [ThreadLocal]
    class var fForeignCatchData: ^Void;
    [ThreadLocal]
    class var fForeignUnwindException: ^Void;
    {$ENDIF}
    {$ENDIF}
    class method getModuleHandle: rtl.HMODULE;
    begin
      if fModuleHandle = nil then fModuleHandle := rtl.GetModuleHandleW(nil);
      exit fModuleHandle;
    end;

  public
    [SymbolName('_beginthread')]
    class method _beginthread( // NATIVE CODE
    start: BeginThreadFunc;
    stack: Integer;
    arg: ^Void): rtl.HANDLE;
    begin
      var lStart: Object := new Tuple<BeginThreadFunc, ^Void>(start, arg);
      exit rtl.CreateThread(nil, stack, method (lpThreadParameter: rtl.LPVOID): rtl.DWORD
        begin
          BoehmGC.RegisterThread();
          var lVal := Tuple<BeginThreadFunc, ^Void>(InternalCalls.Cast<Object>(lpThreadParameter));
          lVal.Item1(lVal.Item2);
        end, InternalCalls.Cast(lStart), 0, nil);
    end;

    {$IFDEF I386}
    [SymbolName(#1'__allmul'), CallingConvention(CallingConvention.Stdcall)]
    class method __allmul(aVal: rtl.ULONGLONG; aVal2: rtl.ULONGLONG): rtl.LONGLONG;
    begin
      exit aVal * aVal2;
    end;

    [SymbolName(#1'__allshl'), CallingConvention(CallingConvention.Stdcall), InlineAsmAttribute("
    pushl %ecx
    pushl %edx
    pushl %eax
    calll org__allshl
    ret", '', false, false)]
    class method _allshl(aVal: rtl.LONGLONG; aVal2: rtl.LONG): rtl.LONGLONG; external;

    [SymbolName(#1'__allshr'), CallingConvention(CallingConvention.Stdcall), InlineAsmAttribute("
    pushl %ecx
    pushl %edx
    pushl %eax
    calll org__allshr
    ret", '', false, false)]
    class method _allshr(aVal: rtl.LONGLONG; aVal2: rtl.LONG): rtl.LONGLONG; external;

    [SymbolName(#1'__aullshr'), CallingConvention(CallingConvention.Stdcall), InlineAsmAttribute("
    pushl %ecx
    pushl %edx
    pushl %eax
    calll org__aullshr
    ret", '', false, false)]
    class method _aullshr(aVal: rtl.ULONGLONG; aVal2: rtl.LONG): rtl.ULONGLONG; external;

    [SymbolName(#1'org__allshl'), CallingConvention(CallingConvention.Stdcall)]
    class method org_allshl(aVal: rtl.LONGLONG; aVal2: rtl.LONG): rtl.LONGLONG;
    begin
      exit aVal shl Byte(aVal2);
    end;

    [SymbolName(#1'org__allshr'), CallingConvention(CallingConvention.Stdcall)]
    class method org_allshr(aVal: rtl.LONGLONG; aVal2: rtl.LONG): rtl.LONGLONG;
    begin
      exit aVal shr Byte(aVal2);
    end;

    [SymbolName(#1'org__aullshr'), CallingConvention(CallingConvention.Stdcall)]
    class method org_aullshr(aVal: rtl.ULONGLONG; aVal2: rtl.LONG): rtl.ULONGLONG;
    begin
      exit aVal shr Byte(aVal2);
    end;
    {$ENDIF}

    [SymbolName('strstr')]
    class method strstr(str1, str2: ^AnsiChar): ^AnsiChar;
    begin
      if str1 = nil then exit nil;
      while str2 <> nil do begin
        if str2^ = str1^ then begin
          var lTmp1 := str2;
          var lTmp2 := str1;
          loop begin
            if lTmp1^ = #0 then exit str1;
            if lTmp2^ = #0 then exit nil;
            if lTmp2^ <> lTmp1^ then break;
            inc(lTmp1);
            inc(lTmp2);
          end;
        end;
        str1 := str1 + 1;
      end;
      exit nil;
    end;

    [SymbolName('__GSHandlerCheck')]
    class method _GSHandlerCheck;
    begin
      raise new NotSupportedException;
    end;

    [SymbolName('fclose')]
    class method fclose(afn: FILEHANDLE);
    begin
      afn.Dispose();
    end;

    [SymbolName('__stdio_common_vfprintf')]
    class method ___stdio_common_vfprintf(
    _Options: UInt64;
    _Stream: ^File;
    _Format: ^AnsiChar;
    _Locale: ^Void;
    _ArgList: ^Void): Integer;
    begin
      // empty.
    end;

    [SymbolName('__security_check_cookie'), Inlineasm('ret', '', false, false)]
    class method __security_check_cookie(_StackCookie: UIntPtr);  external;

    [SymbolName('__stdio_common_vsnprintf_s')]
    class method __stdio_common_vsnprintf_s( _Options: UInt64; _Buffer: ^AnsiChar; _BufferCount: IntPtr; _MaxCount: IntPtr; _Format: ^AnsiChar; _Locale: ^Void; _ArgList: ^Void): Integer;
    begin
      memcpy(_Buffer, _Format, Math.Min(ExternalCalls.strlen(_Format), Integer(_BufferCount)));
    end;

    [SymbolName('__acrt_iob_func')]
    class method __acrt_iob_func(a: Integer): FILEHANDLE;
    begin
      case a of
        0: exit GCHandle.Allocate(new FileStream(rtl.GetStdHandle(rtl.STD_INPUT_HANDLE), FileAccess.Read));
        1: exit GCHandle.Allocate(new FileStream(rtl.GetStdHandle(rtl.STD_OUTPUT_HANDLE), FileAccess.Write));
        2: exit GCHandle.Allocate(new FileStream(rtl.GetStdHandle(rtl.STD_ERROR_HANDLE), FileAccess.Write));
      end;
      exit &default(FILEHANDLE);
    end;

    [SymbolName('_time64')]
    class method _time64(aVal: ^Int64): Int64;
    begin
      result := (DateTime.UtcNow.Ticks - DateTime.Now.UnixDateOffset) / DateTime.TicksPerSecond;
      if aVal <> nil then
        aVal^ := result;
    end;

    [SymbolName('_gmtime64_s')]
    class method _gmtime64_s(tmdest: ^__struct_tm; aVal: ^Int64): Integer;
    begin
      var lValue := aVal^;
      var DT := new DateTime(lValue * DateTime.TicksPerSecond + DateTime.UnixDateOffset);

      tmdest^.tm_sec := DT.Second;
      tmdest^.tm_min := DT.Minute;
      tmdest^.tm_hour := DT.Hour;
      tmdest^.tm_mday := DT.Day;
      tmdest^.tm_wday := DT.DayOfWeek;
      tmdest^.tm_mon := DT.Month - 1;
      tmdest^.tm_year := DT.Year - 1900;
      var lD := (DT.Date.Ticks - new DateTime(DT.Year, 1,1).Ticks);
      tmdest^.tm_yday := lD / DateTime.TicksPerDay;
    end;

    [SymbolName('ferror')]
    class method ferror: Integer; empty;

    [SymbolName('fopen')]
    class method fopen(afn: ^AnsiChar; aMode: ^AnsiChar): FILEHANDLE;
    begin
      var lMode := FileMode.Open;
      var lAcc := FileAccess.ReadWrite;
      var lModeStr := String.FromPAnsiChar(aMode);
      if lModeStr.Contains('w') then begin
        lMode := FileMode.OpenOrCreate;
      end else begin
        lMode := FileMode.Open;
        lAcc := FileAccess.Read;
      end;

      try
        var lFN := new FileStream(String.FromPAnsiChar(afn), lMode, lAcc);
        if lModeStr.Contains('a') then
          lFN.Seek(0, SeekOrigin.End);
        exit GCHandle.Allocate(lFN);
      except
        exit default(GCHandle);
      end;
    end;

    [SymbolName('fwrite')]
    class method fwrite(aPtr: ^Byte; aSize: IntPtr; aCount: IntPtr; aFS: GCHandle): IntPtr;
    begin
      exit FileStream(aFS.Target).Write(aPtr, aSize * aCount);
    end;


    [SymbolName('fread')]
    class method fread(aPtr: ^Byte; aSize: IntPtr; aCount: IntPtr; aFS: GCHandle): IntPtr;
    begin
      exit FileStream(aFS.Target).Read(aPtr, aSize * aCount);
    end;

    [SymbolName('fgets')]
    class method fgets(aStr: ^Byte; aNum: Integer; aFS: GCHandle): ^Byte;
    begin
      dec(aNum);
      var lRes := FileStream(aFS.Target).Read(aStr, aNum);
      if lRes = 0 then exit nil;

      aStr[lRes] := 0;

      exit aStr;
    end;

    [SymbolName('fseek')]
    class method fseek(aFS: GCHandle; aOffset: IntPtr; aOrg: Integer): IntPtr;
    begin
      exit FileStream(aFS.Target).Seek(aOffset, if aOrg = rtl.SEEK_SET then SeekOrigin.Begin else if aOrg = rtl.SEEK_END then SeekOrigin.End else SeekOrigin.Current);
    end;


    [SymbolName('ftell')]
    class method ftell(aFS: GCHandle): IntPtr;
    begin
      exit FileStream(aFS.Target).Position;
    end;

    class var fRan: Random;

    [SymbolName('rand')]
    class method rand: Integer;
    begin
      if fRan = nil then fRan := new Random();
      exit fRan.Random();
    end;

    [SymbolName(#1'@__security_check_cookie@4'), CallingConvention(CallingConvention.Stdcall), Inlineasm('ret', '', false, false)]
    class method __security_check_cookie(v: Integer); external;

    [SymbolName('__report_rangecheckfailure')]
    method __report_rangecheckfailure();
    begin
      raise new Exception('Range check failure!');
    end;

    [SymbolName('calloc')]
    class method calloc(anum, asize: IntPtr): ^Void;
    begin
      result := malloc(anum * asize);
      memset(result, 0, anum * asize);
    end;

    [SymbolName('getenv')]
    class method getenv(name: ^AnsiChar): ^AnsiChar; empty;
    [SymbolName('atoi')]
    class method atoi(a: ^AnsiChar): Integer; empty; // used by GC but since getenv never returns a value, this will never hit
    [SymbolName('atol')]
    class method atol(a: ^AnsiChar): Integer; empty; // used by GC but since getenv never returns a value, this will never hit
    [SymbolName('strtoul')]
    class method strtoul(a: ^AnsiChar; endptr: ^^AnsiChar; abase: Integer): Cardinal; empty; // used by GC but since getenv never returns a value, this will never hit
    [SymbolName('_strtoui64')]
    class method _strtoui64(a: ^AnsiChar; endptr: ^^AnsiChar; abase: Integer): UInt64; empty; // used by GC but since getenv never returns a value, this will never hit
    [SymbolName('_errno')]
    class var _errno: Integer;
    [SymbolName('_fltused'), Used]
    class var _fltused: Integer;
    [SymbolName('_beginthreadex')]
    class method _beginthreadex( security: ^Void; stack_size: Int32; proc: rtl.PTHREAD_START_ROUTINE; arglist: ^Void; initflag: Cardinal; thrdaddr: rtl.LPDWORD): rtl.HANDLE;
    [SymbolName('_endthreadex')]
    class method _endthreadex(aval: Cardinal);
    [SymbolName('atexit')]
    class method atexit(func: atexitfunc);
    class method FinalizeModule(aModule: rtl.HMODULE);
    [SymbolName('exit')]
    class method &exit(ex: Integer);
    [SymbolName('memcpy')]
    class method memcpy(destination, source: ^Void; aNum: NativeInt): ^Void;
    [SymbolName('memmove'), Used]
    class method memmove(destination, source: ^Void; aNum: NativeInt): ^Void;
    [SymbolName('memset')]
    class method memset(ptr: ^Void; value: Integer; aNum: NativeInt): ^Void;
    [SymbolName('strlen')]
    class method strlen(c: ^AnsiChar): Integer;
    [SymbolName('wcslen')]
    class method wcslen(c: ^Char): Integer;

    {$IF not (ARM64 or ARM64EC)}
    {$IFDEF _WIN64}
    [SymbolName('__chkstk'), Naked, DisableOptimizations, DisableInliningAttribute, Used]
    {$ELSE}
    [SymbolName('_chkstk'), Naked, DisableOptimizations, DisableInliningAttribute, Used]
    {$ENDIF}
    class method _chkstk;
    {$ENDIF}

    // WARNING, malloc/free are NOT good functions to use, but libgc needs these to get started
    [SymbolName('malloc')]
    class method malloc(size: NativeInt): ^Void;
    [SymbolName('realloc')]
    class method realloc(ptr: ^Void; size: NativeInt): ^Void;
    [SymbolName('free')]
    class method free(v: ^Void);
    [SymbolName('_msize')]
    class method _msize(ptr: ^Void): NativeInt;
    //{$IFNDEF _WIN64}
    [SymbolName('_vsnprintf')]
    class method noop__vsnprintf; empty;
    //{$ELSE}
    [SymbolName('__stdio_common_vsprintf')]
    class method noop__vsnprintf2; empty;
    //{$ENDIF}
    // These call debugbreak; they're helpers for compiling stuff with DEBUG on
    [SymbolName('_wassert')]
    class method _wassert;
    [SymbolName('_CrtDbgReport')]
    class method _CrtDbgReport;

    class method highbit(i: UInt64): Integer;

    [SymbolName(#1'__aullrem'), CallingConvention(CallingConvention.Stdcall), Used]
    class method uint64remainder(dividend, divisor: UInt64): UInt64;
    [SymbolName(#1'__allrem'), CallingConvention(CallingConvention.Stdcall), Used]
    class method int64remainder(dividend, divisor: Int64): Int64;
    [SymbolName(#1'__aulldiv'), CallingConvention(CallingConvention.Stdcall), Used]
    class method uint64divide(dividend, divisor: UInt64): UInt64;
    [SymbolName(#1'__alldiv'), CallingConvention(CallingConvention.Stdcall), Used]
    class method int64divide(dividend, divisor: Int64): Int64;
    {$IFDEF ARM64}
    [SymbolName('__C_specific_handler')]
    class method __C_specific_handler; empty;
    [SymbolName('__stack_base__')]
    class var __stack_base__: IntPtr := 0;
    [SymbolName('_setjmpex'), Naked, DisableOptimizations, DisableInliningAttribute]
    class method setjmpex(var buf: rtl.jmp_buf);
    begin
      // Nothing needed on arm64 here.
    end;
    {$ELSEIF ARM64EC}
    // EC's collector uses __builtin_unwind_init, not the legacy GC-only setjmp.
    {$ELSEIF _WIN64}
    [SymbolName('_setjmp'), Naked, DisableOptimizations, DisableInliningAttribute]
    class method setjmp(var buf: rtl.jmp_buf);
    {$ELSEIF i386}
    [SymbolName('_setjmp3'), Naked, DisableOptimizations, DisableInliningAttribute]
    class method setjmp3(var buf: rtl.jmp_buf; var ctx: ^Void);
    {$ENDIF}

    {$IFDEF _WIN64}
    [SymbolName('_elements_exception_handler'), DisableInliningAttribute] // 32bits windows only!!
    method ExceptionHandler(arec: ^rtl.EXCEPTION_RECORD; EstablisherFrame: UInt64; context: rtl.PCONTEXT; dispatcher: rtl.PDISPATCHER_CONTEXT ): Integer;
    {$ELSEIF i386}
    [SymbolName('_elements_exception_handler'), CallingConvention(CallingConvention.Stdcall), DisableInliningAttribute] // 32bits windows only!!
    method ExceptionHandler([InReg]inmsvcinfo: ^MSVCExceptionInfo; arec: ^rtl.EXCEPTION_RECORD; aOrgregFrame: ^ElementsRegistrationFrame; context: rtl.PCONTEXT; dispatcher: ^Void): Integer;
    {$ELSE}
    {$ERROR Unsupported Architecture}
    {$ENDIF}

    [SymbolName('ElementsRaiseException'), DllExport]
    class method RaiseException(aRaiseAddress: ^Void; aRaiseFrame: ^Void; aRaiseObject: Object);

    class property ModuleHandle: rtl.HMODULE read fModuleHandle write fModuleHandle;
    class property MainThreadID: rtl.DWORD read fMainThreadID;

    const ElementsExceptionCode = $E0428819;

    [SymbolName('fmaxf')]
    class method fmaxf(x, y: Single): Single;
    begin
      exit if x > y then x else y;
    end;

    [SymbolName('strtod')]
    class method strtod(str: ^AnsiChar; aEndPtr: ^^AnsiChar): Double;
    begin
      Convert.TryParseDouble(String.FromPAnsiChar(str), out result, false);
    end;

    [SymbolName('strtol')]
    class method strtol(str: ^AnsiChar; aEndPtr: ^^AnsiChar; aBase: Integer): Integer;
    begin
      var lStr := String.FromPAnsiChar(str);
      if lStr.StartsWith('0x') then begin
        Convert.TryHexStringToUInt64(lStr.Substring(2), out var lVal);
        exit lVal;
      end else begin
        Convert.TryParseInt64(lStr, out var lVal, false);
        exit lVal;
      end;
    end;

    [SymbolName('toupper')]
    class method ToUpper(c: AnsiChar): AnsiChar;
    begin
      if c in ['a'..'z'] then
        c := AnsiChar((Integer(c) - Integer('a')) + Integer('A'));
      exit c;
    end;

    [SymbolName('tolower')]
    class method ToLower(c: AnsiChar): AnsiChar;
    begin
      if c in ['A'..'Z'] then
        c := AnsiChar((Integer(c) - Integer('A')) + Integer('a'));
      exit c;
    end;

    [SymbolName('frexp')]
    class method frexp(x: Double; e: ^Integer): Double;
    begin
      var lVal := ^Int64(@x)^;
      var exp := (lVal shr 52) and ($7ff);
      if exp = 0 then begin
        if x = 0 then begin
          e^ := 0;
          exit x;
        end;
        x := frexp(1.8446744073709552E+19 * x, e);
        e := e - 64;
        exit x;
      end;
      e^ := exp - $3fe;
      lVal := (lVal and $800fffffffffffff) or $3fe0000000000000;
      exit ^Double(@lVal)^;
    end;


    [SymbolName('fminf')]
    class method fminf(x, y: Single): Single;
    begin
      exit if x < y then x else y;
    end;

    [SymbolName('fmax')]
    class method fmax(x, y: Double): Double;
    begin
      exit if x > y then x else y;
    end;

    [SymbolName('fmin')]
    class method fmin(x, y: Double): Double;
    begin
      exit if x < y then x else y;
    end;

    // Keep the libc export independent of Math.LLVMVectorLib's file-local helper.
    [SymbolName('Sleef_roundf1')]
    class method SleefRoundSingle(x: Single): Single; private; external;

    [SymbolName('roundf')]
    class method roundf(x: Single): Single;
    begin
      // llvm.round.f32 can lower back to roundf on targets without SSE4.1.
      // Use SLEEF directly so this export cannot call itself through Math.Round.
      exit SleefRoundSingle(x);
    end;

    [SymbolName('strcmp')]
    class method strcmp(a, b: ^AnsiChar): Integer;
    begin
      if (a = nil) and (b = nil) then exit 0;
      if (a = nil) or (b = nil) then exit if a = nil then 1 else -1;
      loop begin
        if a^ > b^ then exit 1;
        if a^ < b^ then exit -1;
        if a^ = #0 then exit 0;
        inc(a);
        inc(b);
      end;
    end;

    [SymbolName('strncmp')]
    class method strncmp(a, b: ^AnsiChar; num: NativeInt): Integer;
    begin
      if (a = nil) and (b = nil) then exit 0;
      if (a = nil) or (b = nil) then exit if a = nil then 1 else -1;
      if num = 0 then exit 0;
      loop begin
        if a^ > b^ then exit 1;
        if a^ < b^ then exit -1;
        if a^ = #0 then exit 0;
        inc(a);
        inc(b);
        dec(num);
        if num = 0 then exit 0;
      end;
    end;

    [SymbolName('memcmp')]
    class method memcmp(a, b: ^Byte; num: NativeInt): Integer;
    begin
      if (a = nil) and (b = nil) then exit 0;
      if (a = nil) or (b = nil) then exit if a = nil then 1 else -1;
      if num = 0 then exit 0;
      {$IFDEF ARM64}
      // Read only complete blocks, including when a buffer ends at a guard page.
      // A differing block falls through to byte order, not integer word order.
      while num >= sizeOf(MemoryBlock) do begin
        var lDifference: UInt32 := 0;
        for i := 0 to sizeOf(MemoryBlock) - 1 do
          lDifference := lDifference or UInt32(a[i] xor b[i]);
        if lDifference <> 0 then
          break;
        inc(a, sizeOf(MemoryBlock));
        inc(b, sizeOf(MemoryBlock));
        dec(num, sizeOf(MemoryBlock));
      end;
      if num = 0 then
        exit 0;
      {$ENDIF}
      loop begin
        if a^ > b^ then exit 1;
        if a^ < b^ then exit -1;
        inc(a);
        inc(b);
        dec(num);
        if num = 0 then exit 0;
      end;
    end;

    [SymbolName('_localtime64_s')]
    class method _localtime64_s(var x: __struct_tm; aTime: Int64);
    begin
      var dt := new DateTime(DateTime.UnixDateOffset + (aTime * DateTime.TicksPerSecond));
      x.tm_sec := dt.Second;
      x.tm_min := dt.Minute;
      x.tm_hour := dt.Hour;
      x.tm_mday := dt.Day;
      x.tm_mon := dt.Month - 1;
      x.tm_year := dt.Year - 1900;
      x.tm_wday := Integer(dt.DayOfWeek);
      x.tm_yday := (dt.Ticks - new DateTime(dt.Year, 1, 1).Ticks) / DateTime.TicksPerDay +1;
    end;

    class var fRandom: Random; volatile;
    class var fRandomLock: Integer;

    [SymbolName('rand_s')]
    class method rand_s(out x: UInt32): Integer;
    begin
      Utilities.SpinLockEnter(var fRandomLock);
      var lRandom := fRandom;
      if lRandom = nil then begin
        lRandom := new Random;
        fRandom := lRandom;
      end;
      x := lRandom.Random();
      Utilities.SpinLockExit(var fRandomLock);
      exit 0;
    end;

    [SymbolName('system')]
    class method system(aVal: ^AnsiChar): Integer;
    begin
      var lCmd := String.FromPAnsiChar(aVal).Trim;
      var lArgs := new List<String>;
      while length(lCmd) > 0 do begin
        if lCmd[0] ='"' then begin
          var n := lCmd.IndexOf('"');
          lArgs.Add(lCmd.Substring(1, -1));
          lCmd := lCmd.Substring(n+1).Trim;
        end else begin
          var n := lCmd.IndexOf(' ');
          lArgs.Add(lCmd.Substring(0, n));
          lCmd := lCmd.Substring(n+1).Trim;
        end;
      end;
      lCmd := lArgs.FirstOrDefault;
      if lArgs.Count > 0 then lArgs.RemoveAt(0);
      exit Process.Run(lCmd, lArgs, out var lStdOut, out var lStdErr);
    end;
    [SymbolName('_getcwd')]
    class method _getcwd(aDest: ^AnsiChar; aLen: Integer): ^AnsiChar;
    begin
      var lDir := Environment.CurrentDirectory.ToAnsiChars;
      if length(lDir) +1 > aLen then exit nil;
      strncpy(aDest, @lDir[0], lDir.Length + 1);
      exit aDest;
    end;

    [SymbolName('_chdir')]
    class method _chdir(aDest: ^AnsiChar): Integer;
    begin
      exit Integer(rtl.SetCurrentDirectoryA(String.FromPAnsiChar(aDest)));
    end;

    [SymbolName('strpbrk')]
    class method strpbrk(str1, str2: ^AnsiChar): ^AnsiChar;
    begin
      while str1^ <> #0 do begin
        var lTest := str2;
        while lTest^ <> #0 do begin
          if lTest^ = str1^ then exit str1;
          inc(lTest);
        end;
        inc(str1);
      end;
      exit nil;
    end;

    [SymbolName('strncpy')]
    class method strncpy(aDest, aSrc: ^AnsiChar; n: Integer): ^AnsiChar;
    begin
      result := aDest;
      while (n > 0) and (aSrc^ <> #0) do begin
        aDest^ := aSrc^;
        aDest := aDest + 1;
        aSrc := aSrc + 1;
        dec(n);
      end;
      while n > 0 do begin
        aDest^ := #0;
        aDest  := aDest + 1;
        dec(n);
      end;
    end;

    [SymbolName('strchr')]
    class method strchr(str: ^AnsiChar; c: Integer): ^AnsiChar;
    begin
      var lChar := Byte(c and $FF);
      loop begin
        if Byte(str^) = lChar then exit str;
        if str^ = #0 then exit nil;
        inc(str);
      end;
    end;

    [SymbolName('strrchr')]
    class method strrchr(str: ^AnsiChar; c: Integer): ^AnsiChar;
    begin
      var lHit: ^AnsiChar := nil;
      var lChar := Byte(c and $FF);
      loop begin
        if Byte(str^) = lChar then lHit := str;
        if str^ = #0 then break;
        inc(str);
      end;
      exit lHit;
    end;

    [SymbolName('srand')]
    class method srand(val: UInt32);
    begin
      fRandom.Set(val);
    end;

    [SymbolName('_byteswap_ulong')]
    class method _byteswap_ulong(i: UInt32): UInt32;
    begin
      exit (i shl 24) or (i shr 24) or ((i shr 8) and $FF00) or ((i shl 8) and $FF0000);
    end;

    [SymbolName('_byteswap_ushort')]
    class method _byteswap_ushort(i: UInt16): UInt16;
    begin
      exit (i shl 8) or (i shr 8);
    end;

  end;

  {$G+}
  {$HIDE H7}{$HIDE H6}
  __struct_tm = public record
  public
    tm_sec,
    tm_min,
    tm_hour,
    tm_mday,
    tm_mon,
    tm_year,
    tm_wday,
    tm_yday,
    tm_isdst: Integer;
  end;
  {$SHOW H7}{$SHOW H6}

  DllMainType = public method (aModule: rtl.HMODULE; aReason: rtl.DWORD; aReserved: ^Void): Boolean;

  ThreadRec = public class
  public
    property Call: rtl.PTHREAD_START_ROUTINE;
    property Arg: ^Void;
  end;

  ElementsRegistrationFrame = public record
  public
    ESP: ^Void;
    Next: ^ElementsRegistrationFrame;
    Handler: ^Void;
    TryLevel: Cardinal;
  end;

  MSVCExceptionInfo = public record
  public
    MagicNumber: UInt32; // 429065506
    NumUnwindMap: Int32;
    UnwindMap: {$IFDEF _WIN64}Int32{$ELSE}^MSVCUnwindMap{$ENDIF}; // array
    NumTryBlocks: Int32;
    TryBlockMap: {$IFDEF _WIN64}Int32{$ELSE}^MSVCTryMap{$ENDIF};
    IPMapEntries: UInt32;
    IPMapEntry: {$IFDEF _WIN64}Int32{$ELSE}^MSVCIpToSate{$ENDIF};
    {$IFDEF _WIN64}
    UnwindHelp: Int32;
    ESTypeList: Int32; // image-relative RVA, also on 64-bit Windows
    EHFlags: Int32;
    {$ENDIF}
    // From LLVM
    //   uint32_t           IPMapEntries; // always 0 for x86
    //   IPToStateMapEntry *IPToStateMap; // always 0 for x86
    //   uint32_t           UnwindHelp;   // non-x86 only
    //   ESTypeList        *ESTypeList;
    //   int32_t            EHFlags;
    // }
    // EHFlags & 1 -> Synchronous exceptions only, no async exceptions.
    // EHFlags & 2 -> ???
    // EHFlags & 4 -> The function is noexcept(true), unwinding can't continue.
  end;

  MSVCIpToSate = public record
  public
    IP: UInt32;
    State: Integer;
  end;

  MSVCUnwindMap = public record
  public
    ToState: Int32;
    Cleanup: {$IFDEF _WIN64}Int32{$ELSE}MSVCCleanup{$ENDIF};
  end;

  MSVCTryMap = public record
  public
    TryLow,
    TryHigh,
    CatchHigh,
    NumCatches: Int32;
    HandlerType: {$IFDEF _WIN64}Int32{$ELSE}^MSVCHandlerType{$ENDIF};
  end;

  ElementsExceptionType = public record
  public
    &Type: ^Void;
    &Filter: ElementsFilter;
  end;

  ElementsFilter = public function(FP: ^Void): Boolean;

  MSVCHandlerType = public record
  public
    Adjectives: Int32; // from the exception record
    &Type: {$IFDEF _WIN64}Int32{$ELSE}^ElementsExceptionType{$ENDIF};
    CatchObjOffset: Int32;
    Handler: {$IFDEF _WIN64}Int32{$ELSE}MSVCCleanup{$ENDIF};
    {$IFDEF _WIN64}ParentFrameOffset: Int32;{$ENDIF}
  end;

  MSVCCleanup = public procedure();

  method HResultCheck(aVal: rtl.HRESULT); public;
  begin
    if aVal = rtl.S_OK then exit;
    raise new ArgumentException('HResult error: '+aVal);
  end;

  {$IFNDEF ISLAND_PACKAGE_RUNTIME}
  [SymbolName('__elements_entry_point'), &Weak]
  method UserEntryPoint(args: array of String): Integer; external;

  [SymbolName('__elements_dll_main'), &Weak]
  method DllMain(aModule: rtl.HMODULE; aReason: rtl.DWORD; aReserved: ^Void): Boolean; external;

  {$ENDIF}

// This is needed by anything msvc compiled; it's the offset in fs for the tls array
var
  {$IFNDEF ISLAND_PACKAGE_RUNTIME}
  [Used, StaticallyInitializedField]
  _dllmain: DllMainType := @DllMain; public;
  {$ENDIF}
  [SymbolName('_tls_index'), Used, StaticallyInitializedField]
  _tls_index: Cardinal; public;


  [SectionName(".CRT$XIA"), SymbolName('__xi_a'), StaticallyInitializedField]
  __xi_a: MSVCCleanup := nil; public;
  [SectionName(".CRT$XIZ"), SymbolName('__xi_z'), StaticallyInitializedField]
  __xi_z: MSVCCleanup := nil; public;

  [SectionName(".CRT$XCA"), SymbolName('__xc_a'), StaticallyInitializedField]
  __xc_a: MSVCCleanup := nil; public;
  [SectionName(".CRT$XCZ"), SymbolName('__xc_z'), StaticallyInitializedField]
  __xc_z: MSVCCleanup := nil; public;

  [SectionName(".CRT$XTA"), SymbolName('__xt_a'), StaticallyInitializedField]
  __xt_a: MSVCCleanup := nil; public;
  [SectionName(".CRT$XTZ"), SymbolName('__xt_z'), StaticallyInitializedField]
  __xt_z: MSVCCleanup := nil; public;

  [SectionName(".CRT$XPA"), SymbolName('__xp_a'), StaticallyInitializedField]
  __xp_a: MSVCCleanup := nil; public;
  [SectionName(".CRT$XPZ"), SymbolName('__xp_z'), StaticallyInitializedField]
  __xp_z: MSVCCleanup := nil; public;



  [SectionName('.tls'), SymbolName('_tls_start'), StaticallyInitializedField]
  _tls_start: NativeInt := 0; public;
  [SectionName('.tls$ZZZ'), SymbolName('_tls_end'), StaticallyInitializedField]
  _tls_end: NativeInt := 0; public;

  [SectionName(".CRT$XLA"), SymbolName('__xl_a'), StaticallyInitializedField]
  __xl_a: rtl.PIMAGE_TLS_CALLBACK := nil; public;
  [SectionName(".CRT$XLEL"), SymbolName('__elements_tls_callback'), Used(), StaticallyInitializedField]
  __elements_tls_callback: rtl.PIMAGE_TLS_CALLBACK := @elements_tls_callback; public;
  [SectionName(".CRT$XLZ"), SymbolName('__xl_z'), StaticallyInitializedField]
  __xl_z: rtl.PIMAGE_TLS_CALLBACK := nil; public;

  [SectionName('.rdata$T'), SymbolName('_tls_used'), Used, StaticallyInitializedField]
  _tls_used: {$IFDEF _WIN64}rtl.IMAGE_TLS_DIRECTORY64{$ELSE}rtl.IMAGE_TLS_DIRECTORY {$ENDIF}:=
    new {$IFDEF _WIN64}rtl.IMAGE_TLS_DIRECTORY64{$ELSE}rtl.IMAGE_TLS_DIRECTORY {$ENDIF}(
    StartAddressOfRawData := NativeUInt(@_tls_start),
    EndAddressOfRawData := NativeUInt (@_tls_end),
    AddressOfIndex := NativeUInt(@_tls_index),
    AddressOfCallBacks := NativeInt(^NativeInt(@__xl_a)+1 ),
    SizeOfZeroFill := 0
    ); readonly; public;

  {$IF ARM64EC}
  // The Windows loader uses this record to initialize the EC transition helpers.
  [SymbolName('__chpe_metadata')] __chpe_metadata: Byte; external;
  {$ENDIF}

  {$IFDEF _WIN64}
  [Used, SymbolName('_load_config_used'), StaticallyInitializedField]
  _load_config_used: rtl.IMAGE_LOAD_CONFIG_DIRECTORY :=
    new rtl.IMAGE_LOAD_CONFIG_DIRECTORY(
    Size := sizeOf(rtl.IMAGE_LOAD_CONFIG_DIRECTORY),
    CHPEMetadataPointer := {$IF ARM64EC}UIntPtr(@__chpe_metadata){$ELSE}0{$ENDIF},
    SecurityCookie := UIntPtr(^UIntPtr(@__security_cookie)),
    //GuardCFCheckFunctionPointer := UIntPtr(^UIntPtr(@__guard_check_icall_fptr)),
    //GuardCFDispatchFunctionPointer := UIntPtr(^UIntPtr(@__guard_dispatch_icall_fptr)),
    GuardCFFunctionTable := UIntPtr(^UIntPtr(@__guard_fids_table)),
    GuardCFFunctionCount := UIntPtr(^UIntPtr(@__guard_fids_count)),
    //GuardFlags := UIntPtr(^UIntPtr(@__guard_flags)),
    GuardAddressTakenIatEntryTable := UIntPtr(^UIntPtr(@__guard_iat_table)),
    GuardAddressTakenIatEntryCount := UIntPtr(^UIntPtr(@__guard_iat_count)),
    GuardLongJumpTargetTable := UIntPtr(^UIntPtr(@__guard_longjmp_table)),
    GuardLongJumpTargetCount := UIntPtr(^UIntPtr(@__guard_longjmp_count))
    ); readonly; public;
  {$ELSEIF i386}
  [Used, SymbolName('_load_config_used'), StaticallyInitializedField]
  _load_config_used: rtl.IMAGE_LOAD_CONFIG_DIRECTORY :=
    new rtl.IMAGE_LOAD_CONFIG_DIRECTORY(
    Size := sizeOf(rtl.IMAGE_LOAD_CONFIG_DIRECTORY),
    SecurityCookie := UIntPtr(^UIntPtr(@__security_cookie)),
    SEHandlerTable := UIntPtr(^UIntPtr(@__safe_se_handler_table)),
    SEHandlerCount := UIntPtr(^UIntPtr(@__safe_se_handler_count)),
    //GuardCFCheckFunctionPointer := UIntPtr(^UIntPtr(@__guard_check_icall_fptr)),
    GuardCFDispatchFunctionPointer := 0, // amd64: __guard_dispatch_icall_fptr
    GuardCFFunctionTable := UIntPtr(^UIntPtr(@__guard_fids_table)),
    GuardCFFunctionCount := UIntPtr(^UIntPtr(@__guard_fids_count)),
    //GuardFlags := UIntPtr(^UIntPtr(@__guard_flags)),
    GuardAddressTakenIatEntryTable := UIntPtr(^UIntPtr(@__guard_iat_table)),
    GuardAddressTakenIatEntryCount := UIntPtr(^UIntPtr(@__guard_iat_count)),
    GuardLongJumpTargetTable := UIntPtr(^UIntPtr(@__guard_longjmp_table)),
    GuardLongJumpTargetCount := UIntPtr(^UIntPtr(@__guard_longjmp_count))
    ); readonly; public;
  {$ELSE}
    {.$ERROR Unsupported Architecture}
  {$ENDIF}

  {$IF ARM64EC}
  // Windows initializes this 64-bit cookie through the load-config directory.
  [SymbolName('__security_cookie'), StaticallyInitializedField] var __security_cookie: UIntPtr := $00002B992DDFA232;
  {$ELSE}
  [SymbolName('__security_cookie'), StaticallyInitializedField] var __security_cookie: Integer := $12345678;
  {$ENDIF}
  //[SymbolName('__guard_check_icall_fptr')] var __guard_check_icall_fptr: Integer; external;
  {$IFDEF _WIN64}
  //[SymbolName('__guard_dispatch_icall_fptr')] var __guard_dispatch_icall_fptr: Integer; external;
  {$ELSE}
  [SymbolName('__safe_se_handler_table'), StaticallyInitializedField] var __safe_se_handler_table: Integer; external;
  [SymbolName('__safe_se_handler_count'), StaticallyInitializedField] var __safe_se_handler_count: Integer; external;
  {$ENDIF}

  [SymbolName('__guard_fids_table')] var __guard_fids_table: Integer; external;
  [SymbolName('__guard_fids_count')] var __guard_fids_count: Integer; external;
  //[SymbolName('__guard_flags')] var __guard_flags: Integer; external;
  [SymbolName('__guard_iat_table')] var __guard_iat_table: Integer; external;
  [SymbolName('__guard_iat_count')] var __guard_iat_count: Integer; external;
  [SymbolName('__guard_longjmp_table')] var __guard_longjmp_table: Integer; external;
  [SymbolName('__guard_longjmp_count')] var __guard_longjmp_count: Integer; external;
  [Used]var ModuleIsLib: Boolean := false;
  var DllProcessAttaching: Boolean := false;
  [Used]var MainThreadId := Thread.CurrentThreadID;

[SymbolName('__elements_tls_callback_method'), Used, CallingConvention(CallingConvention.Stdcall)]
method elements_tls_callback(aHandle: ^Void; aReason: rtl.DWORD; aReserved: ^Void); public;
{$IFNDEF ISLAND_PACKAGE_RUNTIME}
[SymbolName('main')]
method main: Integer;
{$ENDIF}

{$IF ARM64EC}
// LLVM adds ARM64EC's # decoration and generates the matching call thunk.
[SymbolName('__security_init_cookie')]
method InitializeSecurityCookie; external;
{$ENDIF}

{$IFNDEF ISLAND_PACKAGE_RUNTIME}
[SymbolName('mainCRTStartup')]
method mainCRTStartup: Integer;

[SymbolName('WinMainCRTStartup')]
method WinMainCRTStartup: Integer;

[SymbolName('_DllMainCRTStartup'), CallingConvention(CallingConvention.Stdcall), DisableOptimizations, DisableInlining]
method DllMainCRTStartup(aModule: rtl.HMODULE; aReason: rtl.DWORD; aReserved: ^Void): Boolean;
{$ENDIF}

method ElementsThreadHelper(aParam: ^Void): rtl.DWORD;

method CheckForIOError(value: Boolean);
method CheckForLastError(aMessage: String := '');

method malloc(size: NativeInt): ^Void; inline;
begin
  exit ExternalCalls.malloc(size);
end;

method realloc(ptr: ^Void; size: NativeInt): ^Void;inline;
begin
  exit ExternalCalls.realloc(ptr, size);
end;

method free(v: ^Void);inline;
begin
  ExternalCalls.free(v);
end;

method InitCtors;
begin
  var item := @__xi_a;
  repeat
    if item^ <> nil then item^();
    inc(item);
  until item = @__xi_z;

  item := @__xc_a;
  repeat
    if item^ <> nil then item^();
    inc(item);
  until item = @__xc_z;
end;

method FiniCtors;
begin
  var item := @__xp_a;
  repeat
    if item^ <> nil then item^();
    inc(item);
  until item = @__xp_z;

  item := @__xt_a;
  repeat
    if item^ <> nil then item^();
    inc(item);
  until item = @__xt_z;
end;

implementation

method CheckForIOError(value: Boolean);
begin
  if value then Exit;
  CheckForLastError('');
end;

method CheckForLastError(aMessage: String := '');
begin
  var code := rtl.GetLastError;
  if code <> 0 then begin
    var mes := (if aMessage <> '' then  aMessage + ', ' else '')+'OS Error code is '+code.ToString;
    raise new Exception(mes);
  end;
end;

method elements_tls_callback(aHandle: ^Void; aReason: rtl.DWORD; aReserved: ^Void);
begin
  case aReason of
    rtl.DLL_PROCESS_ATTACH: {$IF ARM64EC}InitializeSecurityCookie{$ENDIF};
    rtl.DLL_THREAD_ATTACH:;
    rtl.DLL_THREAD_DETACH:;

  end;
end;


method ExternalCalls.&exit(ex: Integer);
begin
  while atexitlist <> nil do begin
    atexitlist^.func();
    atexitlist := atexitlist^.next;
  end;
  rtl.ExitProcess(ex);
end;

method ExternalCalls.memcpy(destination: ^Void; source: ^Void; aNum: NativeInt): ^Void;
begin
  result := destination;
  if aNum = 0 then exit;
  if source = nil then raise new Exception('source is null');
  if destination = nil then raise new Exception('destination is null');
  if aNum < 0 then raise new Exception('aNum less than zero');
  if destination = source then exit;

  {$IFDEF ARM64}
  while aNum >= sizeOf(MemoryBlock) do begin
    var lSource := ^MemoryBlock(source);
    var lDestination := ^MemoryBlock(destination);
    var lFirst := lSource^.First;
    var lSecond := lSource^.Second;
    lDestination^.First := lFirst;
    lDestination^.Second := lSecond;
    destination := ^Byte(destination) + sizeOf(MemoryBlock);
    source := ^Byte(source) + sizeOf(MemoryBlock);
    dec(aNum, sizeOf(MemoryBlock));
  end;
  {$ENDIF}
  // TODO: Optimize this
  while aNum >= 8 do begin
    ^Int64(destination)^ := ^Int64(source)^;
    destination := ^Void(^Byte(destination) + 8);
    source := ^Void(^Byte(source) + 8);
    dec(aNum, 8);
  end;
  if aNum >= 4 then begin
    ^Int32(destination)^ := ^Int32(source)^;
    destination := ^Void(^Byte(destination) + 4);
    source := ^Void(^Byte(source) + 4);
    dec(aNum, 4);
  end;
  if aNum >= 2 then begin
    ^Int16(destination)^ := ^Int16(source)^;
    destination := ^Void(^Byte(destination) + 2);
    source := ^Void(^Byte(source) + 2);
    dec(aNum, 2);
  end;
  if aNum >= 1 then begin
    ^Byte(destination)^ := ^Byte(source)^;
  end;
end;

method ExternalCalls.memset(ptr: ^Void; value: Integer; aNum: NativeInt): ^Void;
begin
  result := ptr;
  value := value and $FF;
  // Replicate an unsigned value so bytes >= $80 cannot sign-extend the fill word.
  var vval: UInt64 := UInt64(value) * $0101010101010101;
  {$IFDEF ARM64}
  while aNum >= sizeOf(MemoryBlock) do begin
    var lDestination := ^MemoryBlock(ptr);
    lDestination^.First := vval;
    lDestination^.Second := vval;
    ptr := ^Byte(ptr) + sizeOf(MemoryBlock);
    dec(aNum, sizeOf(MemoryBlock));
  end;
  {$ENDIF}
  // TODO: Optimize this
  while aNum >= 8 do begin
    ^Int64(ptr)^ := vval;
    ptr := ^Void(^Byte(ptr) + 8);
    dec(aNum, 8);
  end;
  if aNum >= 4 then begin
    ^Int32(ptr)^ := Int32(vval);
    ptr := ^Void(^Byte(ptr) + 4);
    dec(aNum, 4);
  end;
  if aNum >= 2 then begin
    ^Int16(ptr)^ := Int16(vval);
    ptr := ^Void(^Byte(ptr) + 2);
    dec(aNum, 2);
  end;
  if aNum >= 1 then begin
    ^Byte(ptr)^ := value;
  end;
end;

method ExternalCalls.memmove(destination: ^Void; source: ^Void; aNum: NativeInt): ^Void;
begin
  result := destination;
  if aNum = 0 then exit;
  if source = nil then raise new Exception('source is null');
  if destination = nil then raise new Exception('destination is null');
  if aNum < 0 then raise new Exception('aNum less than zero');
  if destination = source then exit;

  if (source < destination) and (^Void(^Byte(source)+aNum) >= destination) then begin
    {$IFDEF ARM64}
    while aNum >= sizeOf(MemoryBlock) do begin
      dec(aNum, sizeOf(MemoryBlock));
      var lSource := ^MemoryBlock(^Byte(source) + aNum);
      var lDestination := ^MemoryBlock(^Byte(destination) + aNum);
      var lFirst := lSource^.First;
      var lSecond := lSource^.Second;
      lDestination^.First := lFirst;
      lDestination^.Second := lSecond;
    end;
    {$ENDIF}
    // TODO: Optimize this
    while aNum >= 8 do begin
      dec(aNum, 8);
      ^Int64(^Byte(destination) + aNum)^ := ^Int64(^Byte(source) + aNum)^;
    end;
    if aNum >= 4 then begin
      dec(aNum, 4);
      ^Int32(^Byte(destination) + aNum)^ := ^Int32(^Byte(source) + aNum)^;
    end;
    if aNum >= 2 then begin
      dec(aNum, 2);
      ^Int16(^Byte(destination) + aNum)^ := ^Int16(^Byte(source) + aNum)^;
    end;
    if aNum >= 1 then begin
      ^Byte(destination)^ := ^Byte(source)^;
    end;
  end
  else begin
    exit memcpy(destination, source, aNum);
  end;
end;

method ExternalCalls.strlen(c: ^AnsiChar): Integer;
begin
  if c = nil then exit 0;
  result := 0;
  while Byte(c^) <> 0 do begin
    inc(c);
    inc(result);
  end;
end;

method ExternalCalls.atexit(func: atexitfunc);
begin
  var rec := ^atexitrec(malloc(sizeOf(atexitrec)));
  rec^.func := func;
  var lInfo: rtl.MEMORY_BASIC_INFORMATION;
  rec^.moduleHandle := nil;
  if rtl.VirtualQuery(^Void(func), @lInfo, sizeOf(lInfo)) <> 0 then
    rec^.moduleHandle := rtl.HMODULE(lInfo.AllocationBase);
  Utilities.SpinLockEnter(var fAtexitLock);
  try
    rec^.next := atexitlist;
    atexitlist := rec;
  finally
    Utilities.SpinLockExit(var fAtexitLock);
  end;
end;

// Run only callbacks owned by the departing module while its code is mapped.
method ExternalCalls.FinalizeModule(aModule: rtl.HMODULE);
begin
  loop begin
    var lRecord: ^atexitrec := nil;
    Utilities.SpinLockEnter(var fAtexitLock);
    try
      var lLink := @atexitlist;
      while lLink^ <> nil do begin
        if lLink^^.moduleHandle = aModule then begin
          lRecord := lLink^;
          lLink^ := lRecord^.next;
          break;
        end;
        lLink := @lLink^^.next;
      end;
    finally
      Utilities.SpinLockExit(var fAtexitLock);
    end;
    if lRecord = nil then exit;
    // The callback can register another exit callback. Never hold the list
    // lock across user code, and detach its record before invoking it.
    var lCallback := lRecord^.func;
    free(lRecord);
    lCallback();
  end;
end;

method ElementsThreadHelper(aParam: ^Void): rtl.DWORD;
begin
  var aThread:= InternalCalls.Cast<ThreadRec>(aParam);
  try
    result := aThread.Call(aThread.Arg);
  finally
    rtl.ExitThread(result);
  end;
end;


method ExternalCalls._beginthreadex(security: ^Void; stack_size: Int32; proc: rtl.PTHREAD_START_ROUTINE; arglist: ^Void; initflag: Cardinal; thrdaddr: rtl.LPDWORD): rtl.HANDLE;
begin
  var lRec := new ThreadRec;
  lRec.Call := proc;
  lRec.Arg := arglist;
  exit rtl.CreateThread(rtl.LPSECURITY_ATTRIBUTES(security), stack_size, @ElementsThreadHelper, InternalCalls.Cast(lRec), initflag, thrdaddr);
end;

method ExternalCalls._endthreadex(aval: Cardinal);
begin
  // TODO: cleanup TLS!
  rtl.ExitThread(aval);
end;

class method ExternalCalls.malloc(size: NativeInt): ^Void;
begin
  if processheap = nil then processheap := rtl.GetProcessHeap;

  exit rtl.HeapAlloc(processheap, 0, size);
end;

class method ExternalCalls.realloc(ptr: ^Void; size: NativeInt): ^Void;
begin
  if processheap = nil then processheap := rtl.GetProcessHeap;
  if ptr = nil then
    exit rtl.HeapAlloc(processheap, 0, size);
  exit rtl.HeapReAlloc(processheap, 0, ptr, size);
end;

class method ExternalCalls._msize(ptr: ^Void): NativeInt;
begin
  if processheap = nil then processheap := rtl.GetProcessHeap;

  exit rtl.HeapSize(processheap, 0, ptr);
end;


class method ExternalCalls.free(v: ^Void);
begin
  rtl.HeapFree(processheap, 0, v);
end;

class method ExternalCalls.highbit(i: UInt64): Integer;
begin
  if i >= (UInt64(1) shl 32) then  begin
    result := result + 32;
    i := i shr 32;
  end;
  var c := UInt32(i);
  if c >= UInt32(1 shl 16) then begin
    result := result + 16;
    c := c shr 16;
  end;
  if c >= UInt32(1 shl 8) then begin
    result := result + 8;
    c := c shr 8;
  end;
  if c >= UInt32(1 shl 4) then begin
    result := result + 4;
    c := c shr 4;
  end;
  if c >= UInt32(1 shl 2) then begin
    result := result + 2;
    c := c shr 2;
  end;
  if c >= UInt32(1 shl 1) then begin
    result := result + 1;
    c := c shr 1;
  end;
  if c <> 0 then begin
    inc(result);
  end;
end;

class method ExternalCalls.uint64remainder(dividend, divisor: UInt64): UInt64;
begin
  if divisor = dividend then exit 0;
  if divisor = 0 then begin
    {$HINT throw!}
    exit 0;
  end;
  if divisor > dividend then
    exit dividend;
  var rem: UInt64 := dividend;
  var q: UInt64 := 0;

  while rem >= divisor do begin
    var td := divisor;
    var shift := highbit(rem) - highbit(divisor);
    td := td shl shift;
    if (td > rem)  then begin
      dec(shift);
      td := td shr 1;
    end;
    rem := rem - td;

    q := q or (UInt64(1) shl shift);
  end;
  exit rem
end;

class method ExternalCalls.int64remainder(dividend, divisor: Int64): Int64;
begin
  // Normalize using the signed operands, not an unsigned temporary. Unsigned
  // subtraction also represents abs(MinValue) without signed overflow.
  var lDividend := UInt64(dividend);
  var lDivisor := UInt64(divisor);
  if dividend < 0 then lDividend := UInt64(0) - lDividend;
  if divisor < 0 then lDivisor := UInt64(0) - lDivisor;
  var lRemainder := uint64remainder(lDividend, lDivisor);
  if dividend < 0 then lRemainder := UInt64(0) - lRemainder;
  exit Int64(lRemainder);
end;

class method ExternalCalls.uint64divide(dividend, divisor: UInt64): UInt64;
begin
  if divisor = dividend then exit 1;
  if divisor = 0 then begin
    {$HINT throw!}
    exit 0;
  end;
  if divisor > dividend then
    exit 0;
  var rem: UInt64 := dividend;
  var q: UInt64 := 0;

  while rem >= divisor do begin
    var td := divisor;
    var shift := highbit(rem) - highbit(divisor);
    td := td shl shift;
    if (td > rem)  then begin
      dec(shift);
      td := td shr 1;
    end;
    rem := rem - td;

    q := q or (UInt64(1) shl shift);
  end;
  exit q;
end;

class method ExternalCalls.int64divide(dividend, divisor: Int64): Int64;
begin
  // Win32 lowers Int64 division to this helper, including negative divisors
  // introduced by LLVM. Keep both magnitudes unsigned through long division.
  var lDividend := UInt64(dividend);
  var lDivisor := UInt64(divisor);
  if dividend < 0 then lDividend := UInt64(0) - lDividend;
  if divisor < 0 then lDivisor := UInt64(0) - lDivisor;
  var lQuotient := uint64divide(lDividend, lDivisor);
  if (dividend < 0) <> (divisor < 0) then lQuotient := UInt64(0) - lQuotient;
  exit Int64(lQuotient);
end;
{$IFDEF ARM64}
{$ELSEIF ARM64EC}
{$ELSEIF _WIN64}
class method ExternalCalls.setjmp(var buf: rtl.jmp_buf); // Odds are this has some mistakes
begin
  InternalCalls.VoidAsm(
    "
    //movl %rbp, (%rcx)  // What is frame?
    movq %rbx, +8(%rcx)
    movq %rsp, +16(%rcx)
    movq %rbp, +24(%rcx)
    movq %rsi, +32(%rcx)
    movq %rdi, +40(%rcx)
    movq %r12, +48(%rcx)
    movq %r13, +56(%rcx)
    movq %r14, +64(%rcx)
    movq %r15, +72(%rcx)
    // SPARE

    movups %xmm6, +96(%rcx)
    movups %xmm7, +112(%rcx)
    movups %xmm8, +128(%rcx)
    movups %xmm9, +144(%rcx)
    movups %xmm10, +160(%rcx)
    movups %xmm11, +176(%rcx)
    movups %xmm12, +192(%rcx)
    movups %xmm13, +208(%rcx)
    movups %xmm14, +224(%rcx)
    movups %xmm15, +240(%rcx)
    // there's also: EPI, Registration, TryLevel, Cookie, UnwindFunc, Unwinddata, but libgc doesn't need those.
    xor %rax,%rax", "", false, false);
end;
{$ELSEIF i386}
class method ExternalCalls.setjmp3(var buf: rtl.jmp_buf; var ctx: ^Void); // Odds are this has some mistakes
begin
  InternalCalls.VoidAsm(
    "
    movl +4(%esp), %ecx

    movl %ebx, (%ecx)
    movl %ebp, +4(%ecx)
    movl %edi, +8(%ecx)
    movl %esi, +12(%ecx)
    movl %esp, +16(%ecx)
    // there's also: EPI, Registration, TryLevel, Cookie, UnwindFunc, Unwinddata, but libgc doesn't need those.
    xor %eax,%eax", "", false, false);
end;
{$ELSE}
  {$ERROR Unsupported Architecture}
{$ENDIF}

{$IF ARM64 or ARM64EC}
class method StackProbe._chkstk;
begin
  // This version is licensed under the Apache License v2.0 with LLVM Exceptions. See https://llvm.org/LICENSE.txt; from the LLVM compiler-rt project.
  InternalCalls.VoidAsm(
  "
        lsl    x16, x15, #4
        mov    x17, sp
  loop:
        sub    x17, x17, #4096
        subs   x16, x16, #4096
        ldr    xzr, [x17]
        b.gt   loop
        ret
  ", "", true, false);
end;
{$ELSE}
class method ExternalCalls._chkstk;
begin
  {$IF X86_64}
  // This version is dual licensed under the MIT and the University of Illinois Open Source Licenses. See LICENSE.TXT for details; from the llvm compiler-RT project.
  InternalCalls.VoidAsm(
  "
        push   %rcx
        push   %rax
        cmp    $$0x1000,%rax
        lea    24(%rsp),%rcx
        jb     done
  loop:
          sub    $$0x1000,%rcx
          test   %rcx,(%rcx)
          sub    $$0x1000,%rax
          cmp    $$0x1000,%rax
          ja     loop
  done:
          sub    %rax,%rcx
          test   %rcx,(%rcx)
          pop    %rax
          pop    %rcx
          ret
  ", "", false, false);
  {$ELSEIF I386}
  InternalCalls.VoidAsm(
  "
    push %ecx  // save EcX as the caller doesn't expect ANY changes to registers, except EAX which holds the nr of bytes
    leal 4(%esp), %ecx // top of the stack after returning from this function
    cmpl $$0x1000, %eax
    jb done // if below 4096, done
  loop:
    subl $$0x1000, %eax  // decrease the count by 4096
    subl $$0x1000, %ecx  // decrease (ie grow) the stack bt 4096
    testl %ecx, (%ecx) // touch it
    cmpl $$0x1000, %eax
    jae loop // if above or equal to 4096, loop
  done:
    xchg %eax, %ecx
    subl %ecx, %eax
    movl 4(%esp), %ecx // store the original top of stack in ecx
    movl %ecx, (%eax) // place it back at the top of the new stack
    movl (%esp), %ecx // restore ecx
    movl %eax, %esp
    ret
  ", "", false, false);
  {$ELSE}
    {$ERROR Unsupported Architecture}
  {$ENDIF}
end;
{$ENDIF}

class method ExternalCalls._wassert;
begin
  rtl.DebugBreak;
end;

class method ExternalCalls._CrtDbgReport;
begin
  rtl.DebugBreak;
end;

{$IF ARM64EC}
// Naked preserves the register arguments and assembly return value during LTO.
// LLVM funclets can address the parent locals through x19 as well as x29.
[InlineAsm("
        stp     x29, x30, [sp, #-32]!
        str     x19, [sp, #16]
        mov     x29, x1
        mov     x19, x2
        blr     x0
        ldr     x19, [sp, #16]
        ldp     x29, x30, [sp], #32
        ret
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method CallCatch64(aCall: NativeInt; aEBP: NativeInt; aBase: NativeInt): NativeInt; external;

[InlineAsm("
        stp     x29, x30, [sp, #-32]!
        str     x19, [sp, #16]
        mov     x29, x1
        mov     x19, x4
        adr     x4, catch_return
        str     x4, [x2]
        mov     x5, sp
        str     x5, [x3]
        blr     x0
catch_return:
        ldr     x19, [sp, #16]
        ldp     x29, x30, [sp], #32
        ret
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method CallCatch64AfterUnwind(aCall: NativeInt; aEBP: NativeInt; var aReturnAddress: NativeInt; var aReturnStack: NativeInt; aBase: NativeInt): NativeInt; external;

[InlineAsm("
        mov     sp, x1
        br      x0
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method ExitCatchFunclet(aReturnAddress: NativeInt; aReturnStack: NativeInt); external;
{$ELSEIF ARM64}
[SymbolName('__elements_call_cleanup_funclet'), InlineAsm("
        .seh_proc __elements_call_cleanup_funclet

        stp x19, x20, [sp, #-160]!
        .seh_save_regp_x x19, 160
        stp x21, x22, [sp, #16]
        .seh_save_regp x21, 16
        stp x23, x24, [sp, #32]
        .seh_save_regp x23, 32
        stp x25, x26, [sp, #48]
        .seh_save_regp x25, 48
        stp x27, x28, [sp, #64]
        .seh_save_regp x27, 64
        stp x29, x30, [sp, #80]
        .seh_save_fplr 80
        stp d8, d9, [sp, #96]
        .seh_save_fregp d8, 96
        stp d10, d11, [sp, #112]
        .seh_save_fregp d10, 112
        stp d12, d13, [sp, #128]
        .seh_save_fregp d12, 128
        stp d14, d15, [sp, #144]
        .seh_save_fregp d14, 144
        .seh_endprologue
        // Funclets can address parent locals through x19 as well as x29.
        ldp x19, x20, [x1]
        ldp x21, x22, [x1, #16]
        ldp x23, x24, [x1, #32]
        ldp x25, x26, [x1, #48]
        ldp x27, x28, [x1, #64]
        ldr x29, [x1, #80]
        ldp d8, d9, [x1, #88]
        ldp d10, d11, [x1, #104]
        ldp d12, d13, [x1, #120]
        ldp d14, d15, [x1, #136]
        blr     x0

        .seh_startepilogue
        ldp d8, d9, [sp, #96]
        .seh_save_fregp d8, 96
        ldp d10, d11, [sp, #112]
        .seh_save_fregp d10, 112
        ldp d12, d13, [sp, #128]
        .seh_save_fregp d12, 128
        ldp d14, d15, [sp, #144]
        .seh_save_fregp d14, 144
        ldp x29, x30, [sp, #80]
        .seh_save_fplr 80
        ldp x27, x28, [sp, #64]
        .seh_save_regp x27, 64
        ldp x25, x26, [sp, #48]
        .seh_save_regp x25, 48
        ldp x23, x24, [sp, #32]
        .seh_save_regp x23, 32
        ldp x21, x22, [sp, #16]
        .seh_save_regp x21, 16
        ldp x19, x20, [sp], #160
        .seh_save_regp_x x19, 160
        .seh_endepilogue
        ret
        .seh_endproc
", "", true, false), Naked, DisableInlining, DisableOptimizations]

method CallCatch64(aCall: NativeInt; aNonVolatileRegisters: NativeInt): NativeInt; external;

[SymbolName('__elements_call_catch_funclet'), InlineAsm("
        .seh_proc __elements_call_catch_funclet
        stp x19, x20, [sp, #-160]!
        .seh_save_regp_x x19, 160
        stp x21, x22, [sp, #16]
        .seh_save_regp x21, 16
        stp x23, x24, [sp, #32]
        .seh_save_regp x23, 32
        stp x25, x26, [sp, #48]
        .seh_save_regp x25, 48
        stp x27, x28, [sp, #64]
        .seh_save_regp x27, 64
        stp x29, x30, [sp, #80]
        .seh_save_fplr 80
        stp d8, d9, [sp, #96]
        .seh_save_fregp d8, 96
        stp d10, d11, [sp, #112]
        .seh_save_fregp d10, 112
        stp d12, d13, [sp, #128]
        .seh_save_fregp d12, 128
        stp d14, d15, [sp, #144]
        .seh_save_fregp d14, 144
        .seh_endprologue
        // Funclets can address parent locals through x19 as well as x29.
        ldp x19, x20, [x1]
        ldp x21, x22, [x1, #16]
        ldp x23, x24, [x1, #32]
        ldp x25, x26, [x1, #48]
        ldp x27, x28, [x1, #64]
        ldr x29, [x1, #80]
        ldp d8, d9, [x1, #88]
        ldp d10, d11, [x1, #104]
        ldp d12, d13, [x1, #120]
        ldp d14, d15, [x1, #136]
        adr     x4, catch_return
        str     x4, [x2]
        mov     x5, sp
        str     x5, [x3]
        blr     x0
catch_return:
        .seh_startepilogue
        ldp d8, d9, [sp, #96]
        .seh_save_fregp d8, 96
        ldp d10, d11, [sp, #112]
        .seh_save_fregp d10, 112
        ldp d12, d13, [sp, #128]
        .seh_save_fregp d12, 128
        ldp d14, d15, [sp, #144]
        .seh_save_fregp d14, 144
        ldp x29, x30, [sp, #80]
        .seh_save_fplr 80
        ldp x27, x28, [sp, #64]
        .seh_save_regp x27, 64
        ldp x25, x26, [sp, #48]
        .seh_save_regp x25, 48
        ldp x23, x24, [sp, #32]
        .seh_save_regp x23, 32
        ldp x21, x22, [sp, #16]
        .seh_save_regp x21, 16
        ldp x19, x20, [sp], #160
        .seh_save_regp_x x19, 160
        .seh_endepilogue
        ret
        .seh_endproc
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method CallCatch64AfterUnwind(aCall: NativeInt; aNonVolatileRegisters: NativeInt; var aReturnAddress: NativeInt; var aReturnStack: NativeInt): NativeInt; external;

[InlineAsm("
        mov     sp, x1
        br      x0
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method ExitCatchFunclet(aReturnAddress: NativeInt; aReturnStack: NativeInt); external;
{$ELSEIF X86_64}
// A deferred raise exits the catch without its epilogue. Preserve every Windows
// nonvolatile register here, and describe the frame for exceptions in cleanups.
[SymbolName('__elements_call_cleanup_funclet'), InlineAsm("
.seh_proc __elements_call_cleanup_funclet
pushq %rbp
.seh_pushreg %rbp
pushq %rbx
.seh_pushreg %rbx
pushq %rsi
.seh_pushreg %rsi
pushq %rdi
.seh_pushreg %rdi
pushq %r12
.seh_pushreg %r12
pushq %r13
.seh_pushreg %r13
pushq %r14
.seh_pushreg %r14
pushq %r15
.seh_pushreg %r15
subq $$200, %rsp
.seh_stackalloc 200
movaps %xmm6, 32(%rsp)
.seh_savexmm %xmm6, 32
movaps %xmm7, 48(%rsp)
.seh_savexmm %xmm7, 48
movaps %xmm8, 64(%rsp)
.seh_savexmm %xmm8, 64
movaps %xmm9, 80(%rsp)
.seh_savexmm %xmm9, 80
movaps %xmm10, 96(%rsp)
.seh_savexmm %xmm10, 96
movaps %xmm11, 112(%rsp)
.seh_savexmm %xmm11, 112
movaps %xmm12, 128(%rsp)
.seh_savexmm %xmm12, 128
movaps %xmm13, 144(%rsp)
.seh_savexmm %xmm13, 144
movaps %xmm14, 160(%rsp)
.seh_savexmm %xmm14, 160
movaps %xmm15, 176(%rsp)
.seh_savexmm %xmm15, 176
.seh_endprologue
movq %rdx, %rbp
movq %rdx, 8(%rsp)
callq *%rcx
movaps 32(%rsp), %xmm6
movaps 48(%rsp), %xmm7
movaps 64(%rsp), %xmm8
movaps 80(%rsp), %xmm9
movaps 96(%rsp), %xmm10
movaps 112(%rsp), %xmm11
movaps 128(%rsp), %xmm12
movaps 144(%rsp), %xmm13
movaps 160(%rsp), %xmm14
movaps 176(%rsp), %xmm15
addq $$200, %rsp
popq %r15
popq %r14
popq %r13
popq %r12
popq %rdi
popq %rsi
popq %rbx
popq %rbp
retq
.seh_endproc
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method CallCatch64(aCall: NativeInt; aEBP: NativeInt): NativeInt; external;

// A re-raise leaves the funclet through ExitCatchFunclet, bypassing its
// epilogue. Preserve every Win64 nonvolatile register for that return path.
[SymbolName('__elements_call_catch_funclet'), InlineAsm("
.seh_proc __elements_call_catch_funclet
pushq %rbp
.seh_pushreg %rbp
pushq %rbx
.seh_pushreg %rbx
pushq %rsi
.seh_pushreg %rsi
pushq %rdi
.seh_pushreg %rdi
pushq %r12
.seh_pushreg %r12
pushq %r13
.seh_pushreg %r13
pushq %r14
.seh_pushreg %r14
pushq %r15
.seh_pushreg %r15
subq $$200, %rsp
.seh_stackalloc 200
movaps %xmm6, 32(%rsp)
.seh_savexmm %xmm6, 32
movaps %xmm7, 48(%rsp)
.seh_savexmm %xmm7, 48
movaps %xmm8, 64(%rsp)
.seh_savexmm %xmm8, 64
movaps %xmm9, 80(%rsp)
.seh_savexmm %xmm9, 80
movaps %xmm10, 96(%rsp)
.seh_savexmm %xmm10, 96
movaps %xmm11, 112(%rsp)
.seh_savexmm %xmm11, 112
movaps %xmm12, 128(%rsp)
.seh_savexmm %xmm12, 128
movaps %xmm13, 144(%rsp)
.seh_savexmm %xmm13, 144
movaps %xmm14, 160(%rsp)
.seh_savexmm %xmm14, 160
movaps %xmm15, 176(%rsp)
.seh_savexmm %xmm15, 176
.seh_endprologue
movq %rdx, %rbp
movq %rdx, 8(%rsp)
leaq catch_return(%rip), %rax
movq %rax, (%r8)
movq %rsp, (%r9)
callq *%rcx
catch_return:
movaps 32(%rsp), %xmm6
movaps 48(%rsp), %xmm7
movaps 64(%rsp), %xmm8
movaps 80(%rsp), %xmm9
movaps 96(%rsp), %xmm10
movaps 112(%rsp), %xmm11
movaps 128(%rsp), %xmm12
movaps 144(%rsp), %xmm13
movaps 160(%rsp), %xmm14
movaps 176(%rsp), %xmm15
addq $$200, %rsp
popq %r15
popq %r14
popq %r13
popq %r12
popq %rdi
popq %rsi
popq %rbx
popq %rbp
retq
.seh_endproc
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method CallCatch64AfterUnwind(aCall: NativeInt; aEBP: NativeInt; var aReturnAddress: NativeInt; var aReturnStack: NativeInt): NativeInt; external;

[InlineAsm("
movq %rdx, %rsp
jmpq *%rcx
", "", false, false), Naked, DisableInlining, DisableOptimizations]
method ExitCatchFunclet(aReturnAddress: NativeInt; aReturnStack: NativeInt); external;
{$ELSEIF i386}
// Elements: a funclet call changes EBP and clobbers all volatile registers.
// Use a complete cdecl bridge: the old inline-asm constraints let LLVM keep
// the helper's SEH chain link in EDX across the call, corrupting FS:[0] on return.
// Preserve the bridge caller's nonvolatile registers and leave the result in EAX.
[InlineAsm("
pushl %ebp
pushl %ebx
pushl %esi
pushl %edi
movl 20(%esp), %eax
movl 24(%esp), %ebp
calll *%eax
popl %edi
popl %esi
popl %ebx
popl %ebp
retl
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method CallCatch32(aCall: NativeInt; aEBP: NativeInt): NativeInt; external;
{$ELSE}
  {$ERROR Unsupported Architecture}
{$ENDIF}

method ExternalCalls.RaiseException(aRaiseAddress: ^Void; aRaiseFrame: ^Void; aRaiseObject: Object);
begin
  {$IFDEF _WIN64}
  if fCatchActive then begin
    fDeferredException := coalesce(aRaiseObject, fCatchException);
    fDeferredRaise := true;
    fCatchRaiseAddress := NativeInt(if aRaiseAddress = nil then Utilities.GetReturnAddress(0) else aRaiseAddress);
    ExitCatchFunclet(fCatchReturnAddress, fCatchReturnStack);
  end;
  {$ENDIF}
  // Catch funclets must finish their deferred cleanups before a native rethrow.
  {$IF I386 OR _WIN64 OR ARM64EC}
  if aRaiseObject is IForeignException then
    IForeignException(aRaiseObject).RaiseNative(if aRaiseAddress = nil then Utilities.GetReturnAddress(0) else aRaiseAddress);
  {$ENDIF}
  var lData: array[0..2] of NativeUInt;
  lData[1] := NativeUInt(if aRaiseAddress = nil then Utilities.GetReturnAddress(0) else aRaiseAddress);
  lData[2] := NativeUInt(aRaiseFrame);
  lData[0] := NativeUInt(InternalCalls.Cast(aRaiseObject));
  {$IFDEF _WIN64}
  rtl.RaiseException(ElementsExceptionCode, rtl.EXCEPTION_NONCONTINUABLE, 3, ^UInt64(@lData[0]));
  {$ELSE}
  rtl.RaiseException(ElementsExceptionCode, rtl.EXCEPTION_NONCONTINUABLE, 3, ^UInt32(@lData[0]));
  {$ENDIF}
end;

{$IF I386}
[DisableInlining, DisableOptimizations, LinkOnce]
method MyRtlUnwind(TargetFrame: IntPtr; TargetIp: IntPtr; ExceptionRecord: IntPtr; ReturnValue: IntPtr);
begin
  InternalCalls.VoidAsm("
  movl $3, %eax
  pushl %eax
  movl $2, %eax
  pushl %eax
  movl $1, %eax
  pushl %eax
  movl $0, %eax
  pushl %eax
  calll  _RtlUnwind@16
  ", "m,m,m,m,~{ebp},~{esp},~{ebx},~{esi},~{edi},~{dirflag},~{fpsr},~{flags}", true, true, [TargetFrame, TargetIp, ExceptionRecord, ReturnValue]);
  if TargetFrame = 0 then // KEEP! This forces it to be linked in, without this call it disapears!
    rtl.RtlUnwind(^Void(TargetFrame), ^Void(TargetIp), rtl.PEXCEPTION_RECORD(ExceptionRecord), ^Void(ReturnValue));
  exit;
end;
{$ENDIF}

{$IF ARM64EC}
[InlineAsm("
        mov     sp, x1
        mov     x29, x2
        br      x0
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method JumpToContinuation64(aAddress, aESP, aEBP: NativeInt); external;
{$ELSEIF ARM64}
[InlineAsm("
       stp     x29, x30, [sp, #-16]!           // 16-byte Folded Spill
        mov     x1, sp
        mov     x2, x29
        blr     x0

        ldp     x29, x30, [sp], #16             // 16-byte Folded Reload
        ret
", "", true, false), DisableInlining, DisableOptimizations]
method JumpToContinuation64(aAddress, aESP, aEBP: NativeInt); external;
{$ELSEIF X86_64}
[InlineAsm("
    movq %r8, %rbp
    movq %rdx, %rsp
    jmpq *%rcx
", "", false, false), DisableInlining, DisableOptimizations]
method JumpToContinuation64(aAddress, aESP, aEBP: NativeInt); external;
{$ELSEIF I386}
(*[InlineAsm("
    movl 12(%esp), %ebp
    movl 4(%esp), %eax
    movl 8(%esp), %esp
    jmpl *%eax
", "", false, false), DisableInlining, DisableOptimizations]*)
[DisableInlining, DisableOptimizations]
method JumpToContinuation32(aAddress, aESP, aEBP, aRegistrationFrame: NativeInt);
begin
  // We bypass the OS dispatcher when resuming the parent. Its temporary
  // registration records must not remain at the head of the SEH chain.
  InternalCalls.VoidAsm("
    movl $3, %fs:0
    movl $2, %ebp
    movl $1, %esp
    jmpl *$0
  ", "r,r,r,r,~{ebp},~{esp},~{dirflag},~{fpsr},~{flags},~{memory}", true, false, aAddress, aESP, aEBP, aRegistrationFrame);
end;
{$ELSE}
  {$ERROR Unsupported Architecture}
{$ENDIF}

{$IFDEF _WIN64}
{$IF X86_64}
// RtlUnwindEx jumps here with the parent stack, not a CALL return address.
// Align helper calls explicitly and restore that stack before continuation.
[SymbolName('__elements_after_unwind_run_catch'), InlineAsm("
movq %rsp, %r11
andq $$-16, %rsp
subq $$48, %rsp
movq %r11, 40(%rsp)
callq __elements_run_catch_after_unwind
movq 40(%rsp), %rsp
testq %rax, %rax
jz deferred_raise
jmpq *%rax
deferred_raise:
movq %rsp, %r11
andq $$-16, %rsp
subq $$48, %rsp
movq %r11, 40(%rsp)
callq __elements_get_deferred_caller_context
movq 40(%rsp), %rsp
movq (%rax), %rsp
movq 8(%rax), %rbp
subq $$8, %rsp
movq 16(%rax), %rcx
movq %rcx, (%rsp)
leaq __elements_raise_deferred_exception(%rip), %rax
jmpq *%rax
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method AfterUnwindRunCatch; external;

{$ELSEIF ARM64EC}
[SymbolName('__elements_after_unwind_run_catch'), InlineAsm("
bl ""#__elements_run_catch_after_unwind""
cbz x0, deferred_raise
br x0
deferred_raise:
bl ""#__elements_get_deferred_caller_context""
ldr x1, [x0]
ldr x29, [x0, #8]
ldr x30, [x0, #16]
mov sp, x1
b ""#__elements_raise_deferred_exception""
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method AfterUnwindRunCatch; external;
{$ELSEIF ARM64}
[SymbolName('__elements_after_unwind_run_catch'), InlineAsm("
bl __elements_run_catch_after_unwind
cbz x0, deferred_raise
br x0
deferred_raise:
bl __elements_get_deferred_caller_context
ldr x1, [x0]
ldr x29, [x0, #8]
ldr x30, [x0, #16]
mov sp, x1
b __elements_raise_deferred_exception
", "", true, false), Naked, DisableInlining, DisableOptimizations]
method AfterUnwindRunCatch; external;
{$ENDIF}

// These three entry points are named inside AfterUnwindRunCatch assembly.
// Keep them visible to LTO, which cannot see those references as IR operands.
[SymbolName('__elements_get_deferred_caller_context'), Used, DisableInlining, DisableOptimizations]
method GetDeferredCallerContext: NativeInt;
begin
  result := NativeInt(@ExternalCalls.fDeferredCallerContext);
end;

// Elements: A cleanup can catch a nested exception and return to the original
// unwind. Preserve its pending catch state, including ARM64's register snapshot.
// Restore only after a normal return: an escaping replacement exception owns the
// new state and unwinds this frame without restoring the abandoned exception.
{$IF NOT ARM64EC}
[DisableInlining]
method CallCleanup64(aCall: NativeInt; aFrame: NativeInt);
begin
  var lCatchHandler: NativeInt := ExternalCalls.fCatchHandler;
  var lCatchFrame: NativeInt := ExternalCalls.fCatchFrame;
  var lCatchEstablisherFrame: UInt64 := ExternalCalls.fCatchEstablisherFrame;
  var lCatchReturnAddress: NativeInt := ExternalCalls.fCatchReturnAddress;
  var lCatchReturnStack: NativeInt := ExternalCalls.fCatchReturnStack;
  var lCatchImageBase: NativeInt := ExternalCalls.fCatchImageBase;
  var lCatchHandlerData: NativeInt := ExternalCalls.fCatchHandlerData;
  var lCatchRaiseAddress: NativeInt := ExternalCalls.fCatchRaiseAddress;
  var lCatchException: Object := ExternalCalls.fCatchException;
  var lDeferredException: Object := ExternalCalls.fDeferredException;
  var lCatchActive: Boolean := ExternalCalls.fCatchActive;
  var lDeferredRaise: Boolean := ExternalCalls.fDeferredRaise;
  var lDeferredCallerContext: DeferredCallerContext := ExternalCalls.fDeferredCallerContext;
  var lSkipCatchFrame: UInt64 := ExternalCalls.fSkipCatchFrame;
  {$IF ARM64}
  var lNonVolatileRegisters: array[0..18] of UInt64;
  memcpy(@lNonVolatileRegisters[0], @ExternalCalls.fCatchNonVolatileRegisters[0], sizeOf(lNonVolatileRegisters));
  {$ENDIF}
  CallCatch64(aCall, aFrame);
  ExternalCalls.fCatchHandler := lCatchHandler;
  ExternalCalls.fCatchFrame := lCatchFrame;
  ExternalCalls.fCatchEstablisherFrame := lCatchEstablisherFrame;
  ExternalCalls.fCatchReturnAddress := lCatchReturnAddress;
  ExternalCalls.fCatchReturnStack := lCatchReturnStack;
  ExternalCalls.fCatchImageBase := lCatchImageBase;
  ExternalCalls.fCatchHandlerData := lCatchHandlerData;
  ExternalCalls.fCatchRaiseAddress := lCatchRaiseAddress;
  ExternalCalls.fCatchException := lCatchException;
  ExternalCalls.fDeferredException := lDeferredException;
  ExternalCalls.fCatchActive := lCatchActive;
  ExternalCalls.fDeferredRaise := lDeferredRaise;
  ExternalCalls.fDeferredCallerContext := lDeferredCallerContext;
  ExternalCalls.fSkipCatchFrame := lSkipCatchFrame;
  {$IF ARM64}
  memcpy(@ExternalCalls.fCatchNonVolatileRegisters[0], @lNonVolatileRegisters[0], sizeOf(lNonVolatileRegisters));
  {$ENDIF}
end;

{$ENDIF}

method RunDeferredCatchCleanups;
begin
  var msvcinfo := ^MSVCExceptionInfo(ExternalCalls.fCatchImageBase + ^Int32(ExternalCalls.fCatchHandlerData)^);
  var lIP := ExternalCalls.fCatchRaiseAddress - ExternalCalls.fCatchImageBase;
  var lIPMap := ^MSVCIpToSate(ExternalCalls.fCatchImageBase + msvcinfo^.IPMapEntry);
  var lIndex := -1;
  for i: Integer := 0 to msvcinfo^.IPMapEntries - 1 do begin
    if lIP > lIPMap[i].IP then
      lIndex := lIPMap[i].State
    else
      break;
  end;

  var lUnwindMap := ^MSVCUnwindMap(ExternalCalls.fCatchImageBase + msvcinfo^.UnwindMap);
  while (lIndex >= 0) and (lIndex < msvcinfo^.NumUnwindMap) do begin
    if lUnwindMap[lIndex].Cleanup <> 0 then
      {$IF ARM64EC}
      CallCatch64(ExternalCalls.fCatchImageBase + lUnwindMap[lIndex].Cleanup, ExternalCalls.fCatchFrame, ExternalCalls.fCatchBasePointer);
      {$ELSE}
      CallCleanup64(ExternalCalls.fCatchImageBase + lUnwindMap[lIndex].Cleanup, ExternalCalls.fCatchFrame);
      {$ENDIF}
    lIndex := lUnwindMap[lIndex].ToState;
  end;
end;

[SymbolName('__elements_run_catch_after_unwind'), Used, DisableInlining, DisableOptimizations]
method RunCatchAfterUnwind: NativeInt;
begin
  {$IF ARM64EC}
  if ExternalCalls.fForeignCatchData <> nil then begin
    var lData := ExternalCalls.fForeignCatchData;
    var lCode := ExternalCalls.fForeignCatchCode;
    ExternalCalls.fForeignCatchData := nil;
    ForeignExceptionImplementation.Caught(lCode, lData, Exception(ExternalCalls.fCatchException));
  end;
  {$ENDIF}
  {$IF NOT ARM64EC}
  if ExternalCalls.fCatchException is IForeignException then
    IForeignException(ExternalCalls.fCatchException).TakeNativeOwnership;
  {$ENDIF}
  ExternalCalls.fDeferredRaise := false;
  ExternalCalls.fCatchActive := true;
  {$IF ARM64EC}
  result := CallCatch64AfterUnwind(ExternalCalls.fCatchHandler, ExternalCalls.fCatchFrame, var ExternalCalls.fCatchReturnAddress, var ExternalCalls.fCatchReturnStack, ExternalCalls.fCatchBasePointer);
  {$ELSE}
  result := CallCatch64AfterUnwind(ExternalCalls.fCatchHandler, ExternalCalls.fCatchFrame, var ExternalCalls.fCatchReturnAddress, var ExternalCalls.fCatchReturnStack);
  {$ENDIF}
  ExternalCalls.fCatchActive := false;
  if ExternalCalls.fDeferredRaise then begin
    RunDeferredCatchCleanups;
    result := 0
  end
  else begin
    ExternalCalls.fCatchHandler := 0;
    ExternalCalls.fCatchFrame := 0;
    ExternalCalls.fCatchEstablisherFrame := 0;
    ExternalCalls.fCatchReturnAddress := 0;
    ExternalCalls.fCatchReturnStack := 0;
    ExternalCalls.fCatchImageBase := 0;
    ExternalCalls.fCatchHandlerData := 0;
    ExternalCalls.fCatchRaiseAddress := 0;
    ExternalCalls.fCatchException := nil;
    ExternalCalls.fDeferredException := nil;
  end;
end;

[SymbolName('__elements_raise_deferred_exception'), Used, DisableInlining, DisableOptimizations]
method RaiseDeferredException;
begin
  var lException := ExternalCalls.fDeferredException;
  ExternalCalls.fSkipCatchFrame := ExternalCalls.fCatchEstablisherFrame;
  ExternalCalls.fCatchHandler := 0;
  ExternalCalls.fCatchFrame := 0;
  ExternalCalls.fCatchEstablisherFrame := 0;
  ExternalCalls.fCatchReturnAddress := 0;
  ExternalCalls.fCatchReturnStack := 0;
  ExternalCalls.fCatchImageBase := 0;
  ExternalCalls.fCatchHandlerData := 0;
  ExternalCalls.fCatchRaiseAddress := 0;
  ExternalCalls.fCatchException := nil;
  ExternalCalls.fDeferredRaise := false;
  ExternalCalls.RaiseException(nil, nil, lException);
end;

method GetMapIndex(aIP: NativeUInt; dispatcher: rtl.PDISPATCHER_CONTEXT): Integer;
begin
  var msvcinfo := ^MSVCExceptionInfo(dispatcher^.ImageBase + ^Int32(dispatcher^.HandlerData)^);
  var lIP := aIP - dispatcher^.ImageBase;
  var lMap := ^MSVCIpToSate(dispatcher^.ImageBase + msvcinfo^.IPMapEntry);
  result := -1;
  for i: Integer := 0 to msvcinfo^.IPMapEntries -1 do begin
    if lIP > lMap[i].IP then
      result := lMap[i].State
    else
      break;
  end;

end;

type CatchHelper = method (pExcept: ^rtl.EXCEPTION_RECORD): NativeInt;
// ARM64 funclets need the parent's preserved registers, including its base and
// frame pointers. ContextRecord has already been unwound to the caller.
method FuncletContext(dispatcher: rtl.PDISPATCHER_CONTEXT): NativeInt;
begin
  {$IF ARM64}
  exit NativeInt(dispatcher^.NonVolatileRegisters);
  {$ELSE}
  exit dispatcher^.EstablisherFrame;
  {$ENDIF}
end;

method IntCallCatch(pExcept: ^rtl.EXCEPTION_RECORD): NativeInt;
begin
  ExternalCalls.fSkipCatchFrame := 0;
  ExternalCalls.fCatchEstablisherFrame := pExcept^.ExceptionInformation[1];
  {$IF ARM64}
  ExternalCalls.fCatchFrame := pExcept^.ExceptionInformation[5];
  {$ELSE}
  ExternalCalls.fCatchFrame := pExcept^.ExceptionInformation[1];
  {$ENDIF}
  ExternalCalls.fCatchHandler := pExcept^.ExceptionInformation[2];
  ExternalCalls.fCatchException := InternalCalls.Cast<Object>(^Void(pExcept^.ExceptionInformation[4]));
  {$IF ARM64EC}
  ExternalCalls.fCatchFrame := pExcept^.ExceptionInformation[7];
  ExternalCalls.fForeignCatchCode := pExcept^.ExceptionInformation[5];
  ExternalCalls.fForeignCatchData := ^Void(pExcept^.ExceptionInformation[6]);
  {$ENDIF}
  var lAfterUnwind: method := @AfterUnwindRunCatch;
  exit NativeInt(^Void(lAfterUnwind));
end;

method CallCatch(aCatch: ^MSVCTryMap; aHandler: ^MSVCHandlerType; arec: ^rtl.EXCEPTION_RECORD; EstFrame: UInt64; context: rtl.PCONTEXT; dispatcher: rtl.PDISPATCHER_CONTEXT; aException: Exception);
begin
  {$IF ARM64EC}
  ExternalCalls.fCatchBasePointer := ^NativeInt(rtl.PDISPATCHER_CONTEXT_ARM64EC(dispatcher)^.NonVolatileRegisters)^;
  {$ENDIF}
  ExternalCalls.fCatchImageBase := dispatcher^.ImageBase;
  ExternalCalls.fCatchHandlerData := NativeInt(dispatcher^.HandlerData);
  {$IF ARM64}
  ExternalCalls.fDeferredCallerContext.StackPointer := dispatcher^.ContextRecord^.Sp;
  // The imported anonymous register union does not expose Fp; it immediately precedes Lr and Sp.
  ExternalCalls.fDeferredCallerContext.FramePointer := ^NativeUInt(NativeInt(@dispatcher^.ContextRecord^.Sp) - 16)^;
  // Resume exception dispatch from the caller return address. Pc still identifies the
  // current protected region and can select its generated rethrow funclet again.
  ExternalCalls.fDeferredCallerContext.InstructionPointer := ^NativeUInt(NativeInt(@dispatcher^.ContextRecord^.Sp) - 8)^;
  {$ELSEIF ARM64EC}
  ExternalCalls.fDeferredCallerContext.StackPointer := dispatcher^.ContextRecord^.Rsp;
  ExternalCalls.fDeferredCallerContext.FramePointer := dispatcher^.ContextRecord^.Rbp;
  // EC's Lr is at CONTEXT+0x120 (x87 slot 0); the imported anonymous union is not exposed.
  ExternalCalls.fDeferredCallerContext.InstructionPointer := ^NativeInt(NativeInt(dispatcher^.ContextRecord) + $120)^;
  {$ELSE}
  ExternalCalls.fDeferredCallerContext.StackPointer := dispatcher^.ContextRecord^.Rsp;
  ExternalCalls.fDeferredCallerContext.FramePointer := dispatcher^.ContextRecord^.Rbp;
  ExternalCalls.fDeferredCallerContext.InstructionPointer := dispatcher^.ContextRecord^.Rip;
  {$ENDIF}
  var eh := &default(rtl.EXCEPTION_RECORD);
  eh.ExceptionCode := rtl.STATUS_UNWIND_CONSOLIDATE;
  eh.ExceptionFlags := rtl.EXCEPTION_NONCONTINUABLE;
  eh.NumberParameters := 15;
  var ch : CatchHelper:= @IntCallCatch;
  eh.ExceptionInformation[0] := UInt64(^Void(ch));
  eh.ExceptionInformation[1] := EstFrame;
  eh.ExceptionInformation[2] := dispatcher^.ImageBase + aHandler^.Handler;
  eh.ExceptionInformation[3] := aCatch^.TryLow;
  eh.ExceptionInformation[4] := UInt64(InternalCalls.Cast(aException));
  {$IF ARM64EC}
  eh.ExceptionInformation[7] := ^NativeUInt(rtl.PDISPATCHER_CONTEXT_ARM64EC(dispatcher)^.NonVolatileRegisters)[10];
  if (arec^.ExceptionCode = $20474343) and (arec^.NumberParameters >= 1) and
     (arec^.ExceptionInformation[0] <> 0) then begin
    // libunwind cleanup frames must see their original GCC exception. Delphi
    // translates STATUS_UNWIND_CONSOLIDATE into another exception recursively.
    ExternalCalls.fForeignUnwindException := ^Void(arec^.ExceptionInformation[0]);
    var lClass := ^UInt64(ExternalCalls.fForeignUnwindException)^;
    if ForeignExceptionImplementation.CanHandle(lClass) then begin
      eh.ExceptionInformation[5] := lClass;
      eh.ExceptionInformation[6] := NativeUInt(ExternalCalls.fForeignUnwindException);
    end;
    ExternalCalls.fForeignCatchRecord := eh;
    eh := arec^;
    eh.NumberParameters := 4;
    eh.ExceptionInformation[1] := EstFrame;
    var lUnwind := ^NativeUInt(ExternalCalls.fForeignUnwindException);
    lUnwind[3] := EstFrame; // _Unwind_Exception.private_[1]: target for _Unwind_Resume.
    rtl.RtlUnwindEx(rtl.PVOID(EstFrame), rtl.PVOID(dispatcher^.ControlPc), @eh,
      ExternalCalls.fForeignUnwindException, context, dispatcher^.HistoryTable);
    exit;
  end;
  {$ENDIF}
  {$IF ARM64}
  // Keep the register snapshot alive after the dispatcher's stack is unwound.
  memcpy(@ExternalCalls.fCatchNonVolatileRegisters[0], dispatcher^.NonVolatileRegisters, 19 * sizeOf(UInt64));
  eh.ExceptionInformation[5] := UInt64(@ExternalCalls.fCatchNonVolatileRegisters[0]);
  // RtlUnwindEx writes its walking context. The original exception context is
  // still needed to unwind through KiUserExceptionDispatch; overwriting it makes
  // that frame unwind back to itself (STATUS_BAD_FUNCTION_TABLE).
  var lUnwindContext := &default(rtl.CONTEXT);
  rtl.RtlUnwindEx(rtl.PVOID(EstFrame), rtl.PVOID(dispatcher^.ControlPc), @eh, nil, @lUnwindContext, dispatcher^.HistoryTable);
  {$ELSE}
  rtl.RtlUnwindEx(rtl.PVOID(EstFrame), rtl.PVOID(dispatcher^.ControlPc), @eh, nil, context, dispatcher^.HistoryTable);
  {$ENDIF}
end;


method ExternalCalls.ExceptionHandler(arec: ^rtl.EXCEPTION_RECORD; EstablisherFrame: UInt64; context: rtl.PCONTEXT; dispatcher: rtl.PDISPATCHER_CONTEXT ): Integer;
begin
  var msvcinfo := ^MSVCExceptionInfo(dispatcher^.ImageBase + ^Int32(dispatcher^.HandlerData)^);

  result := 1; // continue searching
  if msvcinfo^.MagicNumber <> 429065506 then exit;

  var index := GetMapIndex(dispatcher^.ControlPc, dispatcher);

  if 0 <> (arec^.ExceptionFlags and ( rtl.EXCEPTION_UNWINDING or rtl.EXCEPTION_EXIT_UNWIND)) then begin
    var lMap := ^MSVCUnwindMap(dispatcher^.ImageBase + msvcinfo^.UnwindMap);
    {$IF ARM64EC}
    if (arec^.ExceptionCode in [$20474343, $21474343]) and
       (ExternalCalls.fForeignUnwindException <> nil) and
       (arec^.ExceptionInformation[0] = NativeUInt(ExternalCalls.fForeignUnwindException)) and
       (EstablisherFrame = ExternalCalls.fForeignCatchRecord.ExceptionInformation[1]) then begin
      // Foreign frames are gone. Only now switch to Island's catch continuation.
      var lFlags := arec^.ExceptionFlags;
      arec^ := ExternalCalls.fForeignCatchRecord;
      arec^.ExceptionFlags := lFlags;
      ExternalCalls.fForeignCatchRecord := &default(rtl.EXCEPTION_RECORD);
      ExternalCalls.fForeignUnwindException := nil;
    end;
    {$ENDIF}
    {$IF NOT ARM64EC}
    // LLVM initializes this slot to -2. Advance it before calling a cleanup so
    // a replacement exception does not execute the same finally again.
    var lUnwindState := ^Int32(NativeInt(EstablisherFrame) + msvcinfo^.UnwindHelp);
    if lUnwindState^ <> -2 then
      index := lUnwindState^;
    {$ENDIF}
    if (arec^.ExceptionCode = rtl.STATUS_UNWIND_CONSOLIDATE) and (EstablisherFrame = arec^.ExceptionInformation[1]) then begin
      var lTargetState := arec^.ExceptionInformation[3];
      // special exception, we're unwinding to a specific stat
      while (index >= 0) and (index < msvcinfo^.NumUnwindMap) and (&index <> lTargetState) do begin
        {$IF ARM64EC}
        if lMap[index].Cleanup <> 0 then CallCatch64(dispatcher^.ImageBase + lMap[index].Cleanup, ^NativeInt(rtl.PDISPATCHER_CONTEXT_ARM64EC(dispatcher)^.NonVolatileRegisters)[10], ^NativeInt(rtl.PDISPATCHER_CONTEXT_ARM64EC(dispatcher)^.NonVolatileRegisters)^);
        index := lMap[index].ToState;
        {$ELSE}
        var lCleanup := lMap[index].Cleanup;
        index := lMap[index].ToState;
        lUnwindState^ := index;
        if lCleanup <> 0 then
          CallCleanup64(dispatcher^.ImageBase + lCleanup, FuncletContext(dispatcher));
        {$ENDIF}
      end;
      {$IF NOT ARM64EC}
      lUnwindState^ := -2;
      {$ENDIF}
      exit;
    end;
    // unwinding, call finally, this is generally when unwinding completely.
    while (index >= 0) and (index < msvcinfo^.NumUnwindMap) do begin
      {$IF ARM64EC}
      if lMap[index].Cleanup <> 0 then CallCatch64(dispatcher^.ImageBase + lMap[index].Cleanup, ^NativeInt(rtl.PDISPATCHER_CONTEXT_ARM64EC(dispatcher)^.NonVolatileRegisters)[10], ^NativeInt(rtl.PDISPATCHER_CONTEXT_ARM64EC(dispatcher)^.NonVolatileRegisters)^);
      index := lMap[index].ToState;
      {$ELSE}
      var lCleanup := lMap[index].Cleanup;
      index := lMap[index].ToState;
      lUnwindState^ := index;
      if lCleanup <> 0 then
        CallCleanup64(dispatcher^.ImageBase + lCleanup, FuncletContext(dispatcher));
      {$ENDIF}
    end;
  end else begin
    // we're not unwinding, we're looking for an exception handler that takes it
    if ExternalCalls.fSkipCatchFrame = EstablisherFrame then begin
      ExternalCalls.fSkipCatchFrame := 0;
      exit;
    end;
    var exo: Exception;
    if msvcinfo^.NumTryBlocks <> 0 then begin
      var lForeignCode: UInt64 := arec^.ExceptionCode;
      var lForeignData: ^Void := arec;
      {$IF ARM64EC}
      if (arec^.ExceptionCode = $20474343) and (arec^.NumberParameters >= 1) and
         (arec^.ExceptionInformation[0] <> 0) then begin
        lForeignCode := ^UInt64(arec^.ExceptionInformation[0])^;
        lForeignData := ^Void(arec^.ExceptionInformation[0]);
      end;
      {$ENDIF}
      if arec^.ExceptionCode = ElementsExceptionCode then begin
        exo := InternalCalls.Cast<Exception>(^^Void(@arec^.ExceptionInformation)[0]);
      end else if ForeignExceptionImplementation.CanHandle(lForeignCode) then begin
        exo := ForeignExceptionImplementation.Handle(lForeignCode, lForeignData);
      end else if arec^.ExceptionCode = $C0000005 then
        exo := new AccessViolationException
      else
        exo := new WindowsException(arec^.ExceptionCode);
      exo.ExceptionAddress := arec^.ExceptionAddress;
    end;
    if (index <> $FFFFFFFF) then begin
      for i: Integer := 0 to msvcinfo^.NumTryBlocks -1 do begin
        var tb := @(^MSVCTryMap(dispatcher^.ImageBase + msvcinfo^.TryBlockMap)[i]);
        if (index >= tb^.TryLow) and (index <= tb^.TryHigh) then begin
          var ht := ^MSVCHandlerType(dispatcher^.ImageBase + tb^.HandlerType);
          var htt := ^ElementsExceptionType(dispatcher^.ImageBase + ht^.Type);
          if assigned(Utilities.IsInstance(exo, htt^.Type)) then begin
            // restore pointer; but we skip that for now.
            var lCatchOffset := ht^.CatchObjOffset;
            if (lCatchOffset <> 0) then
              ^Exception(EstablisherFrame + lCatchOffset)^ := exo;
            var cond := htt^.Filter;
            {$IF ARM64} // workaround for 85424: Oxygene: bad error for {IFDEF}
            // localrecover offsets for a function with ARM64 funclets are relative to x29.
            if (cond = nil) or (cond(^Void(^NativeUInt(dispatcher^.NonVolatileRegisters)[10]))) then begin
              result := 0;
              CallCatch(tb, ht, arec, EstablisherFrame, context, dispatcher, exo);
            end;
            {$ELSEIF ARM64EC}
            // EC uses ARM64 unwind metadata. Recover the parent x29 from its
            // nonvolatile register snapshot, as catch/cleanup funclets do;
            // interpreting this entry as x64 UNWIND_INFO reads an invalid RVA.
            var lFilterFrame := ^NativeUInt(rtl.PDISPATCHER_CONTEXT_ARM64EC(dispatcher)^.NonVolatileRegisters)[10];
            if (cond = nil) or (cond(^Void(lFilterFrame))) then begin
              result := 0;
              CallCatch(tb, ht, arec, EstablisherFrame, context, dispatcher, exo);
            end;
            {$ELSE}
            // localrecover uses the parent frame register. The exception context
            // still describes the throw site, not this handler's parent frame.
            // UNWIND_INFO byte 3 stores FrameRegister and FrameOffset * 16.
            // The SDK's anonymous union hides UnwindData, the third RUNTIME_FUNCTION DWORD.
            var lFunctionEntry := ^UInt32(dispatcher^.FunctionEntry);
            var lUnwindInfo := ^Byte(dispatcher^.ImageBase + lFunctionEntry[2]);
            var lFilterFrame := EstablisherFrame + NativeUInt(lUnwindInfo[3] and $f0);
            if (cond = nil) or (cond(^Void(lFilterFrame))) then begin
              result := 0;
              CallCatch(tb, ht, arec, EstablisherFrame, context, dispatcher, exo);
            end;
            {$ENDIF}
          end;
        end;
      end;
    end;
  end;
  result := 1;
end;
{$ELSEIF i386}
method ExternalCalls.ExceptionHandler(inmsvcinfo: ^MSVCExceptionInfo; arec: ^rtl.EXCEPTION_RECORD; aOrgregFrame: ^ElementsRegistrationFrame; context: rtl.PCONTEXT; dispatcher: ^Void): Integer;
begin
  var msvcinfo := inmsvcinfo;
  var regFrame := ^ElementsRegistrationFrame(@^NativeInt(aOrgregFrame)[-1]);

  var lBaseAddress := NativeInt(@regFrame^.TryLevel) + 4;
  var lESP := NativeInt(regFrame^.ESP);
  result := 1; // continue searching
  if msvcinfo^.MagicNumber <> 429065506 then exit;

  if 0 <> (arec^.ExceptionFlags and ( rtl.EXCEPTION_UNWINDING or rtl.EXCEPTION_EXIT_UNWIND)) then begin
    // unwinding, call finally
    while (regFrame^.TryLevel <> $FFFFFFFF) and (regFrame^.TryLevel < msvcinfo^.NumUnwindMap)  do begin
      // Elements: advance before cleanup, as on Win64. A replacement exception
      // must continue unwinding without entering this same finally again.
      var lCleanup := msvcinfo^.UnwindMap[regFrame^.TryLevel].Cleanup;
      regFrame^.TryLevel := msvcinfo^.UnwindMap[regFrame^.TryLevel].ToState;
      if lCleanup <> nil then
        CallCatch32(NativeInt(^Void(lCleanup)), lBaseAddress);
    end;
  end else begin
    // we're not unwinding, we're looking for an exception handler that takes it
    var exo: Exception;
    if msvcinfo^.NumTryBlocks <> 0 then begin
      if arec^.ExceptionCode = ElementsExceptionCode then begin
        exo := InternalCalls.Cast<Exception>(^^Void(@arec^.ExceptionInformation)[0]);
      end  else if ForeignExceptionImplementation.CanHandle(arec^.ExceptionCode) then begin
        exo := ForeignExceptionImplementation.Handle(arec^.ExceptionCode, arec);
      end
      else if arec^.ExceptionCode = $C0000005 then
        exo := new AccessViolationException
      else
        exo := new WindowsException(arec^.ExceptionCode);
      exo.ExceptionAddress := arec^.ExceptionAddress;
    end;
    if (regFrame^.TryLevel <> $FFFFFFFF) then begin
      for i: Integer := 0 to msvcinfo^.NumTryBlocks -1 do begin
        var tb := @msvcinfo^.TryBlockMap[i];
        if (regFrame^.TryLevel >= tb^.TryLow) and (regFrame^.TryLevel <= tb^.TryHigh) then begin
          if assigned(Utilities.IsInstance(exo, tb^.HandlerType^.Type^.Type)) then begin
            // restore pointer; but we skip that for now.
            var lCatchOffset := tb^.HandlerType^.CatchObjOffset;
            if (lCatchOffset <> 0) then
              ^Exception(lBaseAddress + lCatchOffset)^ := exo;
            var cond := tb^.HandlerType^.Type^.Filter;
            // Elements: pass the registration end used by catch funclets.
            // The generated filter uses llvm.eh.recoverfp to recover the parent
            // local frame; saved ESP is below locals and cannot identify it.
            if (cond = nil) or (cond(^Void(lBaseAddress))) then begin
              result := 0;
              MyRtlUnwind(IntPtr(aOrgregFrame), nil, IntPtr(arec), nil);
              // now unwind locally
              while (regFrame^.TryLevel <> $FFFFFFFF) and (regFrame^.TryLevel < tb^.CatchHigh) and (regFrame^.TryLevel >= tb^.TryLow) do begin
                // Elements: a throwing cleanup must not be unwound twice.
                var lCleanup := msvcinfo^.UnwindMap[regFrame^.TryLevel].Cleanup;
                regFrame^.TryLevel := msvcinfo^.UnwindMap[regFrame^.TryLevel].ToState;
                if lCleanup <> nil then
                  CallCatch32(NativeInt(^Void(lCleanup)), lBaseAddress);
              end;
              // Native Delphi ownership transfers only after this catch is selected.
              if exo is IForeignException then
                IForeignException(exo).TakeNativeOwnership;
              var lCont := CallCatch32(NativeInt(^Void(tb^.HandlerType^.Handler)), lBaseAddress);
              // LLVM catch funclets replace the parent frame's saved ESP. Restore
              // it so a later catch resumes on the original function stack.
              regFrame^.ESP := ^Void(lESP);
              JumpToContinuation32(lCont, lESP, lBaseAddress, NativeInt(aOrgregFrame));
            end;
          end;
        end;
      end;
    end;
  end;
end;
{$ELSE}
  {$ERROR Unsupported Architecture}
{$ENDIF}

method ExternalCalls.wcslen(c: ^Char): Integer;
begin
  if c = nil then exit 0;
  result := 0;
  while Byte(c^) <> 0 do begin
    inc(c);
    inc(result);
  end;
end;


{$IFNDEF ISLAND_PACKAGE_RUNTIME}
method main: Integer;
begin
  Utilities.Initialize;
  InitCtors;
  try
    try
      // Use the same checked conversion as explicit command-line queries.
      result := UserEntryPoint(Environment.GetCommandLineArgs);
    finally
      FiniCtors;
      while ExternalCalls.atexitlist <> nil do begin
        ExternalCalls.atexitlist^.func();
        ExternalCalls.atexitlist := ExternalCalls.atexitlist^.next;
      end;
    end;
  except
    on E: RuntimeException do begin
      writeLn(E.Message);
      Environment.Exit(E.Code);
    end;
    on E: Exception do raise;
  end;
end;

method mainCRTStartup: Integer;
begin
  {$IF ARM64EC}
  InitializeSecurityCookie;
  {$ENDIF}
  ExternalCalls.fModuleHandle := rtl.GetModuleHandle(nil);
  ExternalCalls.fMainThreadID := rtl.GetCurrentThreadId;
  var lMain := main;
  BoehmGC.UnloadGC;
  ExternalCalls.exit(lMain);
end;

method WinMainCRTStartup: Integer;
begin
  {$IF ARM64EC}
  InitializeSecurityCookie;
  {$ENDIF}
  ExternalCalls.fModuleHandle := rtl.GetModuleHandle(nil);
  var lMain := main;
  BoehmGC.UnloadGC;
  ExternalCalls.exit(lMain);
end;

type
  VoidMethod = method;

method DllMainCRTStartup(aModule: rtl.HMODULE; aReason: rtl.DWORD; aReserved: ^Void): Boolean;
begin
  {$IF ARM64EC}
  if aReason = rtl.DLL_PROCESS_ATTACH then
    InitializeSecurityCookie;
  {$ENDIF}
  var lMain: ^DllMainType := @_dllmain;
  ExternalCalls.fModuleHandle := aModule;
  ModuleIsLib := true;
  if aReason = rtl.DLL_PROCESS_ATTACH then
    DllProcessAttaching := true;

  try
    if aReason = rtl.DLL_PROCESS_ATTACH then
      InitCtors;
    if lMain^ = nil then exit true;
    exit lMain^(aModule, aReason, aReserved);
  finally
    if aReason = rtl.DLL_PROCESS_ATTACH then
      DllProcessAttaching := false;
    if (aReason = rtl.DLL_PROCESS_DETACH) then begin
      FiniCtors;
      while ExternalCalls.atexitlist <> nil do begin
        ExternalCalls.atexitlist^.func();
        ExternalCalls.atexitlist := ExternalCalls.atexitlist^.next;
      end;
      BoehmGC.UnloadGC;
    end;
  end;
end;

{$ENDIF}

end.