namespace RemObjects.Elements.System;
{$IFDEF X86_64}
{$HIDE H7}
type
  X64CallData = record
    _RCX,                  // 0
    _RDX,                  // 8
    _R8,                   // 16
    _R9: NativeUInt;          // 24
    _XMM1,                 // 32
    _XMM2,                 // 40
    _XMM3: Double;         // 48
    Stack: ^Void;          // 56
    Items: NativeInt;         // 64
    SingleBits: Integer;   // 72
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
    f_XMM0: Double;
    f_RAX: NativeUInt;

    // LLVM owns the frame/probes/unwind tables, as in the ARM64 Windows
    // bridge. A naked assembly frame prevented exceptions from crossing Invoke.
    // Keep the existing register marshalling and copy outgoing stack words in
    // their original order; Windows additionally reserves its 32-byte shadow area.
    [DisableInlining, DisableOptimizations]
    class method DoCall(Address: ^Void;out _RAX: NativeUInt;var _XMM0: Double;[InReg]var data: X64CallData);
    begin
      var lFrame: X64InvokeFrame;
      lFrame.Address := Address;
      lFrame.IntegerResult := @_RAX;
      lFrame.FloatResult := @_XMM0;
      lFrame.Registers := @data;
      var lBytes := data.Items * 8;
      var lAllocation := InternalCalls.Alloca(lBytes + 32 + 15);
      var lStack := ^Byte((NativeUInt(lAllocation) + 15) and not NativeUInt(15));
      if lBytes > 0 then
        ExternalCalls.memcpy(lStack + 32, ^Byte(NativeUInt(data.Stack) - NativeUInt(lBytes) + 8), lBytes);
      InternalCalls.VoidAsm("
      movq %rsp, %r14
      movq %r13, %rsp
      movq 24(%r12), %rax
      movq  72(%rax), %rcx  //mov rcx, [rax+72] // single bits

      btq $$1, %rcx         //bt rcx, 1
          jnc g1
      cvtsd2ss 32(%rax),%xmm1 //cvtsd2ss xmm1, [rax+32]
          jmp g1e
          g1:
      movsd 32(%rax),%xmm1    //movsd xmm1, [rax+32]
          g1e:

      btq $$2, %rcx           //bt rcx, 2
          jnc g2
      cvtsd2ss 40(%rax), %xmm2  //cvtsd2ss xmm2, [rax+40]
          jmp g2e
          g2:
      movsd 40(%rax),%xmm2     //movsd xmm2, [rax+40]
          g2e:

      btq $$3, %rcx    //bt rcx, 3
          jnc g3
      cvtsd2ss  48(%rax), %xmm3 //cvtsd2ss xmm3, [rax+48]
          jmp g3e
          g3:
      movsd 48(%rax),%xmm3    //movsd xmm3, [rax+48]
          g3e:
          // rbp-16: address of xmm0
      btq $$0, %rcx    //bt rcx, 0
          jnc g0
      movq 16(%r12),%rdx    //mov rdx, [rbp -24]
      cvtsd2ss (%rdx),%xmm0    //cvtsd2ss xmm0, [rdx]
          jmp g0e
          g0:
      movq 16(%r12),%rdx    //mov rdx, [rbp -24]
      movsd   (%rdx),%xmm0    //movsd xmm0, [rdx]
          g0e:

          // other registers
      movq   (%rax), %rcx     //mov rcx, [rax]
      movq  8(%rax), %rdx     //mov rdx, [rax+8]
      movq 16(%rax), %r8      //mov r8, [rax+16]
      movq 24(%rax), %r9      //mov r9, [rax+24]


      movq (%r12), %rax
      callq *%rax
      movq %r14, %rsp
          // a record result can use rdx and xmm1 too
      movq 24(%r12), %rcx
      movq %rdx, 8(%rcx)
      movsd %xmm1, 32(%rcx)
          // copy result back
      movq  8(%r12), %rdx    //mov RDX, [rbp-16]
      movq %rax,(%rdx)         //mov [RDX], RAX
      movq 24(%r12),%rax      //mov rax, [rbp-32] //registers

      btq $$8, 72(%rax)        //bt [rax+72], 8                 // if atype.basetype  <> btSingle
          jnc g5                        //
      cvtss2sd %xmm0,%xmm1     //cvtss2sd xmm1,xmm0             // convert single to double  into xmm1
      movq 16(%r12), %rdx     //mov rdx,[rbp-24]               // @_xmm0  ;rbp -24
      movsd %xmm1, (%rdx)      //movsd qword ptr [rdx], xmm1    // save  xmm1 to param _xmm0
          jmp g5e                       // exit if atype.basetype  = btSingle

          g5:                           //else if atype.basetype  = btSingle
      movq 16(%r12), %rdx     //mov rdx,[rbp-24]             // @_xmm0  ;rbp -24
      movsd %xmm0, (%rdx)      //movsd qword ptr [rdx], xmm0  // save  xmm1 to param _xmm0

      g5e:

      ", "{r12},{r13},~{rax},~{rcx},~{rdx},~{rsi},~{rdi},~{r8},~{r9},~{r10},~{r11},~{r14},~{xmm0},~{xmm1},~{xmm2},~{xmm3},~{xmm4},~{xmm5},~{cc},~{memory}", true, false, NativeUInt(@lFrame), NativeUInt(lStack));
    end;

    method PushBefore(aData: ^Void; aSize: Integer);
    begin
      var lStack := new array of Byte(length(fStack)+aSize);
      if length(fStack) > 0 then
        ExternalCalls.memcpy(@lStack[0], @fStack[0], length(fStack));
      if aData <> nil then
        ExternalCalls.memcpy(@lStack[length(fStack)], aData, aSize);
      fStack := lStack;
    end;

    procedure StoreReg(data: UInt64);
    begin
      case fRegUsage of
        0: begin inc(fRegUsage); fCallData._RCX:=data; end;
        1: begin inc(fRegUsage); fCallData._RDX:=data; end;
        2: begin inc(fRegUsage); fCallData._R8:=data; end;
        3: begin inc(fRegUsage); fCallData._R9:=data; end;
      else
        PushBefore(@data,8);
      end;
    end;

    procedure StoreRegDouble(data: Double);
    begin
      case fRegUsage of
        0: begin inc(fRegUsage); f_XMM0:=data; end;
        1: begin inc(fRegUsage); fCallData._XMM1:=data; end;
        2: begin inc(fRegUsage); fCallData._XMM2:=data; end;
        3: begin inc(fRegUsage); fCallData._XMM3:=data; end;
      else
        PushBefore(@data,8);
      end;
    end;

    procedure StoreRegSingle(data: Single);
    begin
      case fRegUsage of
        0: begin inc(fRegUsage); fCallData.SingleBits := fCallData.SingleBits or 1; f_XMM0:=data; end;
        1: begin inc(fRegUsage); fCallData.SingleBits := fCallData.SingleBits or 2; fCallData._XMM1:=data; end;
        2: begin inc(fRegUsage); fCallData.SingleBits := fCallData.SingleBits or 4; fCallData._XMM2:=data; end;
        3: begin inc(fRegUsage); fCallData.SingleBits := fCallData.SingleBits or 8; fCallData._XMM3:=data; end;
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
        ExternalCalls.memcpy(fCopies, lContents, lSize);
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
          ExternalCalls.memcpy(@(^^Void(lAlloc)[1]),@(^^Void(InternalCalls.Cast(aParam))[1]), aParamType.SizeOfType);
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
        if (length(lInst.fStack) mod 16) <> 0 then
          lInst.PushBefore(nil, 16 - (length(lInst.fStack) mod 16));
        var pp: ^Byte;
        if length(lInst.fStack) = 0 then pp := nil else pp := @lInst.fStack[length(lInst.fStack)-8];
        lInst.fCallData.Stack := pp;
        lInst.fCallData.Items := length(lInst.fStack) div 8;
        DoCall(aAddress,out  lInst.f_RAX,var lInst.f_XMM0,var lInst.fCallData);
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
          ExternalCalls.memcpy(FFIRecord.Contents(result, aResultType), @lInst.f_RAX, aResultType.SizeOfType);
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

{$ENDIF}
end.