namespace RemObjects.Elements.System;
{$HIDE H7}
// This bridge uses x64 registers and the System V x64 calling convention.
// Use the architecture define from the base FX, including Apple simulators.
{$IFDEF __x86_64__}
type
  X64CallData = record
    _RDI,               //  0
    _RSI,               //  8
    _RDX,               // 16
    _RCX,               // 24
    _R8,                // 32
    _R9: NativeUInt;    // 40
    _XMM1,              // 48
    _XMM2,              // 56
    _XMM3,              // 64
    _XMM4,              // 72
    _XMM5,              // 80
    _XMM6,              // 88
    _XMM7: Double;      // 96
    SingleBits: Integer; //104
  end;




  // The call bridge keeps this data in its LLVM-managed frame while the
  // outgoing argument area temporarily becomes the machine stack pointer.
  X64InvokeFrame = record
    Address: ^Void;
    IntegerResult: ^NativeUInt;
    FloatResult: ^Double;
    Registers: ^X64CallData;
  end;

  FFI = public class
  private
    fStack: array of Byte;
    fCallData: X64CallData;
    fVarData: array of Object;
    fIndex: Integer;
    fCopies: ^Byte;
    fRegUsage: Byte;
    fRegUsageFloat: Byte;
    f_XMM0: Double;
    f_RAX: NativeUInt;

    // LLVM owns the frame/probes/unwind tables, as in the ARM64 Windows
    // bridge. A naked assembly frame prevented exceptions from crossing Invoke.
    // Keep the existing register marshalling and copy outgoing stack words in
    // their original order; Windows additionally reserves its 32-byte shadow area.
    [DisableInlining, DisableOptimizations]
    class method DoCall(Address: ^Void;out _RAX: NativeUInt;[InReg]var data: X64CallData; Stack: ^Void; Items: NativeInt;var _XMM0: Double);
    begin
      var lFrame: X64InvokeFrame;
      lFrame.Address := Address;
      lFrame.IntegerResult := @_RAX;
      lFrame.FloatResult := @_XMM0;
      lFrame.Registers := @data;
      var lBytes := Items * 8;
      var lAllocation := InternalCalls.Alloca(lBytes + 0 + 15);
      var lStack := ^Byte((NativeUInt(lAllocation) + 15) and not NativeUInt(15));
      if lBytes > 0 then
        memcpy(lStack + 0, ^Byte(NativeUInt(Stack) - NativeUInt(lBytes) + 8), lBytes);
      InternalCalls.VoidAsm("
      movq %rsp, %r14
      movq %r13, %rsp
      movq 24(%r12), %rax
      movq 16(%r12), %rdx   //mov rdx,[rbp-24]

      btq $$0, 104(%rax)     //bt [rax+104], 0
      jnc skipxmm0
      cvtsd2ss (%rdx), %xmm0 //cvtsd2ss xmm0,[rdx]
      jmp skipxmm0re
  skipxmm0:
      movq (%rdx), %xmm0     //movq xmm0,[rdx]            // move quadword to xmm0 from _XMM0
  skipxmm0re:

                              // xmm1
      btq $$1, 104(%rax)     //bt [rax+104], 1
      jnc skipxmm1
      cvtsd2ss 48(%rax), %xmm1 //cvtsd2ss xmm1,[rax+48]
      jmp skipxmm1re
  skipxmm1:
      movq 48(%rax), %xmm1        //movq xmm1,[rax+48]         // move quadword to xmm1 from Registers._XMM1
  skipxmm1re:

                                  // xmm2
      btq $$2, 104(%rax)          //bt [rax+104], 2
      jnc skipxmm2
      cvtsd2ss 56(%rax), %xmm2    //cvtsd2ss xmm2,[rax+56]
      jmp skipxmm2re
  skipxmm2:
      movq 56(%rax), %xmm2        //movq xmm2,[rax+56]         // move quadword to xmm2 from Registers._XMM2
  skipxmm2re:

                                  // xmm3
      btq $$3, 104(%rax)          //bt [rax+104], 3
      jnc skipxmm3
      cvtsd2ss 64(%rax), %xmm3    //cvtsd2ss xmm3,[rax+64]
      jmp skipxmm3re
  skipxmm3:
      movq 64(%rax), %xmm3        //movq xmm3,[rax+64]         // move quadword to xmm3 from Registers._XMM3
  skipxmm3re:

                                  // xmm4
      btq $$4, 104(%rax)          //bt [rax+104], 4
      jnc skipxmm4
      cvtsd2ss 72(%rax), %xmm4    //cvtsd2ss xmm4,[rax+72]
      jmp skipxmm4re
  skipxmm4:
      movq 72(%rax), %xmm4        //movq xmm4,[rax+72]         // move quadword to xmm4 from Registers._XMM4
  skipxmm4re:

                                  // xmm5
      btq $$5, 104(%rax)          //bt [rax+104], 5
      jnc skipxmm5
      cvtsd2ss 80(%rax), %xmm5    //cvtsd2ss xmm5,[rax+80]
      jmp skipxmm5re
  skipxmm5:
      movq 80(%rax), %xmm5        //movq xmm5,[rax+80]         // move quadword to xmm5 from Registers._XMM5
  skipxmm5re:

                                  // xmm6
      btq $$6, 104(%rax)          //bt [rax+104], 6
      jnc skipxmm6
      cvtsd2ss 88(%rax), %xmm6    //cvtsd2ss xmm6,[rax+88]
      jmp skipxmm6re
  skipxmm6:
      movq 88(%rax), %xmm6        //movq xmm6,[rax+88]         // move quadword to xmm6 from Registers._XMM6
  skipxmm6re:

                                  // xmm7
      btq $$7, 104(%rax)          //bt [rax+104], 7
      jnc skipxmm7
      cvtsd2ss 96(%rax), %xmm7    //cvtsd2ss xmm7,[rax+96]
      jmp skipxmm7re
  skipxmm7:
      movq 96(%rax), %xmm7        //movq xmm7,[rax+96]         // move quadword to xmm7 from Registers._XMM7
  skipxmm7re:


      movq   (%rax), %rdi         //mov RDI, [rax]
      movq  8(%rax), %rsi         //mov RSI, [rax+ 8]
      movq 16(%rax), %rdx         //mov RDX, [rax+16]
      movq 24(%rax), %rcx         //mov RCX, [rax+24]
      movq 32(%rax), %r8          //mov R8,  [rax+32]
      movq 40(%rax), %r9          //mov R9,  [rax+40]


      movq (%r12), %rax
      callq *%rax
      movq %r14, %rsp
                                  // a record result can use rdx and xmm1 too
      movq 24(%r12), %rcx
      movq %rdx, 16(%rcx)
      movq %xmm1, 48(%rcx)
                                  // copy result back
      movq 8(%r12), %rsi        //mov rsi, [rbp-16]          // _RAX parameter
      movq %rax, (%rsi)           //mov [rsi], RAX
      movq 16(%r12), %rsi        //mov rsi, [rbp-24]          // _XMM0 parameter

                                  // xmm0 res
      movq 24(%r12), %rax        //mov rax, [rbp-32]          // Registers parameter
      btq $$8, 104(%rax)         //bt [rax+104], 8            // if atype.basetype  <> btSingle
      jnc skipres               // then goto skipres else begin
      cvtss2sd %xmm0, %xmm1      //cvtss2sd xmm1,xmm0         // convert single to double  into xmm1
      movq %xmm1, (%rsi)         //movq [rsi],xmm1            // move quadword to _XMM0
      jmp skipresre             // end
  skipres:
      movq %xmm0, (%rsi)         //movq [rsi],xmm0            // move quadword to _XMM0
  skipresre:



      ", "{r12},{r13},~{rax},~{rcx},~{rdx},~{rsi},~{rdi},~{r8},~{r9},~{r10},~{r11},~{r14},~{xmm0},~{xmm1},~{xmm2},~{xmm3},~{xmm4},~{xmm5},~{xmm6},~{xmm7},~{xmm8},~{xmm9},~{xmm10},~{xmm11},~{xmm12},~{xmm13},~{xmm14},~{xmm15},~{cc},~{memory}", true, false, NativeUInt(@lFrame), NativeUInt(lStack));
    end;

    method PushBefore(aData: ^Void; aSize: Integer);
    begin
      var lStack := new array of Byte(length(fStack)+aSize);
      if length(fStack) > 0 then
        memcpy(@lStack[0], @fStack[0], length(fStack));
      if aData <> nil then
        memcpy(@lStack[length(fStack)], aData, aSize);
      fStack := lStack;
    end;

    procedure StoreReg(data: UInt64);
    begin
      case fRegUsage of
        0: begin inc(fRegUsage); fCallData._RDI:=data; end;
        1: begin inc(fRegUsage); fCallData._RSI:=data; end;
        2: begin inc(fRegUsage); fCallData._RDX:=data; end;
        3: begin inc(fRegUsage); fCallData._RCX:=data; end;
        4: begin inc(fRegUsage); fCallData._R8:=data; end;
        5: begin inc(fRegUsage); fCallData._R9:=data; end;
      else
        PushBefore(@data,8);
      end;
    end;

    procedure StoreRegDouble(data: Double);
    begin
      case fRegUsageFloat of
        0: begin inc(fRegUsageFloat); f_XMM0:=data; end;
        1: begin inc(fRegUsageFloat); fCallData._XMM1:=data; end;
        2: begin inc(fRegUsageFloat); fCallData._XMM2:=data; end;
        3: begin inc(fRegUsageFloat); fCallData._XMM3:=data; end;
        4: begin inc(fRegUsageFloat); fCallData._XMM4:=data; end;
        5: begin inc(fRegUsageFloat); fCallData._XMM5:=data; end;
        6: begin inc(fRegUsageFloat); fCallData._XMM6:=data; end;
        7: begin inc(fRegUsageFloat); fCallData._XMM7:=data; end;
      else
        PushBefore(@data,8);
      end;
    end;

    procedure StoreRegSingle(data: Single);
    begin
      case fRegUsageFloat of
        0: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 1;   f_XMM0:=data; end;
        1: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 2;   fCallData._XMM1:=data; end;
        2: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 4;   fCallData._XMM2:=data; end;
        3: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 8;   fCallData._XMM3:=data; end;
        4: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 16;  fCallData._XMM4:=data; end;
        5: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 32;  fCallData._XMM5:=data; end;
        6: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 64;  fCallData._XMM6:=data; end;
        7: begin inc(fRegUsageFloat); fCallData.SingleBits := fCallData.SingleBits or 128; fCallData._XMM7:=data; end;
      else
        // A Single uses the first four bytes of its eight-byte stack slot. The method reads
        // them as they are: nothing converts them back from Double, unlike the registers.
        var lSlot: UInt64 := ^UInt32(@data)^;
        PushBefore(@lSlot, 8);
      end;
    end;

    // The method may change its copy, so do not pass the caller's box. As in a direct
    // call, only the bytes are copied: the box still owns what the record refers to.
    method StoreRecord(aParam: Object; aParamType: &Type);
    begin
      var lContents := FFIRecord.Contents(aParam, aParamType);
      var lRecord := new FFIRecord(aParamType, fIndex, false);
      inc(fIndex, lRecord.ParameterCount);
      if lRecord.ByAddress then begin
        var lSize := aParamType.SizeOfType;
        memcpy(fCopies, lContents, lSize);
        StoreReg(UInt64(fCopies));
        fCopies := fCopies + ((lSize + 15) and not 15);
        exit;
      end;
      for each lPart in lRecord.Parts do begin
        var lBits := FFIRecord.Read(lContents, lPart);
        if lPart.IsFloat then
          StoreRegDouble(^Double(@lBits)^)
        else
          StoreReg(lBits);
      end;
    end;

    method GetPtr64(aParamIndex: Integer; aParam: Object; aParamMode: ArgumentMode;aParamType: &Type);
    begin
      if (aParamMode not in [ArgumentMode.Out, ArgumentMode.Var]) and FFIRecord.IsRecord(aParamType) then begin
        StoreRecord(aParam, aParamType);
        exit;
      end;
      inc(fIndex);
      if aParamMode in [ArgumentMode.Out, ArgumentMode.Var] then begin
        //StoreReg(NativeUInt(@aParam));
        if aParamType.IsValueType then begin
          var lAlloc := DefaultGC.New(aParamType.RTTI, aParamType.SizeOfType + sizeOf(^Void)); // header
          if aParamMode = ArgumentMode.Out then
            memset(@(^^Void(lAlloc)[1]), 0, aParamType.SizeOfType)
          else
            memcpy(@(^^Void(lAlloc)[1]),@(^^Void(InternalCalls.Cast(aParam))[1]), aParamType.SizeOfType);
          StoreReg(UInt64(@(^^Void(lAlloc)[1])));
          fVarData[aParamIndex] := InternalCalls.Cast<Object>(lAlloc);
        end else begin
          fVarData[aParamIndex] := aParam;
          StoreReg(UInt64(@fVarData[aParamIndex]));
        end;
      end
      else case aParamType.Code of
          TypeCodes.Void: assert(false);
          TypeCodes.Boolean:  StoreReg(UInt64(Boolean(aParam)));
          TypeCodes.AnsiChar: StoreReg(UInt64(AnsiChar(aParam)));
          TypeCodes.Char:     StoreReg(UInt64(Char(aParam)));
          TypeCodes.SByte:    StoreReg(UInt64(SByte(aParam)));
          TypeCodes.Byte:     StoreReg(UInt64(Byte(aParam)));
          TypeCodes.Int16:    StoreReg(UInt64(Int16(aParam)));
          TypeCodes.UInt16:   StoreReg(UInt64(UInt16(aParam)));
          TypeCodes.Int32:    StoreReg(UInt64(Int32(aParam)));
          TypeCodes.UInt32:   StoreReg(UInt64(UInt32(aParam)));
          TypeCodes.Int64:    StoreReg(UInt64(Int64(aParam)));
          TypeCodes.UInt64:   StoreReg(UInt64(UInt64(aParam)));
          TypeCodes.Double:   StoreRegDouble(Double(aParam));
          TypeCodes.Single:   StoreRegSingle(Single(aParam));
          TypeCodes.IntPtr:   StoreReg(UInt64(NativeInt(aParam)));
          TypeCodes.UIntPtr:  StoreReg(UInt64(NativeUInt(aParam)));
        else
          if aParamType.IsEnum then
            StoreReg(FFIRecord.EnumValue(aParam, aParamType))
          else
            StoreReg(UInt64(InternalCalls.Cast(aParam)));
        end;
    end;

    constructor; empty;
  public
    class method Call(
      aAddress: ^Void;
      aCallingConv: CallingConvention;
      var aParams: array of Object;
      aParameterFlags: array of ArgumentMode;
      aParameterTypes: array of &Type;
      aResultType: &Type): Object;
      begin
        if aAddress = nil then raise new ArgumentException('Address'); // need address
        var lInst := new FFI;
        lInst.fStack := [];       
        lInst.f_XMM0 := 0;
        lInst.f_RAX := 0;
        lInst.fRegUsage :=0;
        lInst.fRegUsageFloat := 0;
        if assigned(aResultType) and (TypeCodes(aResultType.Code) = (TypeCodes.Single)) then begin
          lInst.fCallData.SingleBits  := lInst.fCallData.SingleBits or 256;
        end;
        var lCopySpace := FFIRecord.CopySpace(aParameterTypes, aParameterFlags);
        if lCopySpace > 0 then
          lInst.fCopies := ^Byte((NativeUInt(InternalCalls.Alloca(lCopySpace + 15)) + 15) and not NativeUInt(15));
        var lRecordResult: FFIRecord;
        var lResultBox: Object;
        if FFIRecord.IsRecord(aResultType) then begin
          lRecordResult := new FFIRecord(aResultType, 0, true);
          if lRecordResult.ByAddress then begin
            lResultBox := FFIRecord.NewBox(aResultType);
            lInst.StoreReg(UInt64(FFIRecord.Contents(lResultBox, aResultType)));
            inc(lInst.fIndex);
          end;
        end;
        for I:Integer := 0 to length(aParams) - 1 do begin
          if (lInst.fVarData = nil) and (aParameterFlags[I] in [ArgumentMode.Var, ArgumentMode.Out]) then lInst.fVarData := new Object[length(aParams)];
          lInst.GetPtr64(I, aParams[I], aParameterFlags[I],  aParameterTypes[I]);
        end;
        var pp: ^Byte;
        if length(lInst.fStack) = 0 then pp := nil else pp := @lInst.fStack[length(lInst.fStack)-8];
        DoCall(aAddress,out  lInst.f_RAX,var lInst.fCallData, pp, length(lInst.fStack) div 8, var lInst.f_XMM0);
        if lInst.fVarData <> nil then begin
          for I: Integer := 0 to length(aParams) - 1 do begin
            if aParameterFlags[I] in [ArgumentMode.Var, ArgumentMode.Out] then begin
              aParams[I] := lInst.fVarData[I];
            end
          end;
        end;

        if assigned(lResultBox) then
          exit lResultBox;
        if assigned(lRecordResult) then
          exit lRecordResult.BoxResult([lInst.f_RAX, lInst.fCallData._RDX], [^UInt64(@lInst.f_XMM0)^, ^UInt64(@lInst.fCallData._XMM1)^]);
        if assigned(aResultType) and aResultType.IsEnum then begin
          result := FFIRecord.NewBox(aResultType);
          memcpy(FFIRecord.Contents(result, aResultType), @lInst.f_RAX, aResultType.SizeOfType);
          exit;
        end;
        if assigned(aResultType) then begin
          case (aResultType.Code) of
            TypeCodes.Single:   exit Single(lInst.f_XMM0);
            TypeCodes.Double:   exit Double(lInst.f_XMM0);
            TypeCodes.Byte:     exit Byte(lInst.f_RAX);
            TypeCodes.Boolean:  exit Boolean(lInst.f_RAX);
            TypeCodes.SByte:    exit SByte(lInst.f_RAX);
            TypeCodes.AnsiChar: exit AnsiChar(lInst.f_RAX);
            TypeCodes.Int16:    exit Int16(lInst.f_RAX);
            TypeCodes.UInt16:   exit UInt16(lInst.f_RAX);
            TypeCodes.Char:     exit Char(lInst.f_RAX);
            TypeCodes.Int32:    exit Int32(lInst.f_RAX);
            TypeCodes.UInt32:   exit UInt32(lInst.f_RAX);
            TypeCodes.IntPtr:   exit NativeInt(lInst.f_RAX);
            TypeCodes.UIntPtr:  exit NativeUInt(lInst.f_RAX);
            TypeCodes.Int64:    exit Int64(lInst.f_RAX);
            TypeCodes.UInt64:   exit UInt64(lInst.f_RAX);
          else
            exit InternalCalls.Cast<Object>(^Void(lInst.f_RAX));
          end;
        end;
      end;
  end;
{$ENDIF cpu64}
end.
