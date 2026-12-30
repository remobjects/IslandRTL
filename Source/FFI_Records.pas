namespace RemObjects.Elements.System;

{$IF (X86_64 OR __x86_64__ OR ARM64 OR i386) AND NOT (WINDOWS AND ARM64)}
type
  // Eight bytes or less of a record that travel in one register or stack slot.
  FFIRecordPart = assembly record
  public
    Offset, Size: Integer;
    IsFloat: Boolean;
  end;

  // MethodInfo.Invoke receives records boxed, but a method expects their contents:
  // in registers when the record is small, or as the address of a copy. This class
  // tells which, for the x86, x64 and POSIX ARM64 bridges. The rules must stay equal to
  // I386ABI, X86_64ABI and AARCH64ABI in the compiler (BaseABI.pas), including their order,
  // because the invoked method was compiled with those. Windows ARM64 has its own
  // implementation in Windows_FFI_arm64.pas.
  FFIRecord = assembly class
  private
    fType: &Type;
    fParts := new List<FFIRecordPart>;

    method Add(aOffset, aSize: Integer; aIsFloat: Boolean);
    begin
      var lPart: FFIRecordPart;
      lPart.Offset := aOffset;
      lPart.Size := aSize;
      lPart.IsFloat := aIsFloat;
      fParts.Add(lPart);
    end;

    class method InstanceFields(aType: &Type): List<FieldInfo>;
    begin
      result := new List<FieldInfo>;
      for each lField in aType.Fields do
        if not lField.IsStatic then
          result.Add(lField);
    end;

    // Pointers and static arrays have no type information, and they are passed
    // differently. Report that instead of calling the method with wrong values.
    class method FieldType(aField: FieldInfo): &Type;
    begin
      result := aField.Type;
      if not assigned(result) then
        raise new NotSupportedException('Reflection cannot pass or return this record: the type of field "' + aField.Name + '" is unknown');
    end;

    class method IsFloat(aType: &Type): Boolean;
    begin
      exit assigned(aType) and (aType.Code in [TypeCodes.Single, TypeCodes.Double]);
    end;

    {$IF ARM64 OR i386}
    class method SameType(a, b: &Type): Boolean;
    begin
      exit assigned(a) and assigned(b) and (ScalarType(a) = ScalarType(b));
    end;

    class method ScalarType(aType: &Type): &Type;
    begin
      if not aType.IsEnum then
        exit aType;
      exit case aType.SizeOfType of
        1: typeOf(Byte);
        2: typeOf(Int16);
        4: typeOf(Int32);
        else typeOf(Int64);
      end;
    end;
    {$ENDIF}

    {$IF i386}
    // x86 has no registers for parameters. A record's bytes go on the stack, unless all its
    // fields share a type other than those listed below: then its address does.
    method Classify(aIndex: Integer; aIsResult: Boolean);
    begin
      var lSize := fType.SizeOfType;
      var lShared: &Type;
      var lHasRecord := false;
      var lFirst := true;
      for each lField in InstanceFields(fType) do begin
        lHasRecord := IsRecord(lField.Type);
        if lHasRecord then
          break;
        if lFirst then
          lShared := lField.Type
        else if not SameType(lShared, lField.Type) then
          lShared := nil;
        lFirst := false;
      end;
      var lCode := if assigned(lShared) then ScalarType(lShared).Code else TypeCodes.None;
      if aIsResult then begin
        if lSize <= 8 then
          Add(0, lSize, ((lSize <= 4) and (lCode = TypeCodes.Single)) or ((lSize > 4) and (lCode = TypeCodes.Double)));
      end
      else if fType = typeOf(Guid) then
        exit // The compiler always passes a Guid by address.
      else if (lSize > 16) or lHasRecord or not assigned(lShared) or
        (lCode in [TypeCodes.Single, TypeCodes.Double, TypeCodes.Int32, TypeCodes.UInt32, TypeCodes.Int64, TypeCodes.UInt64]) then
        Add(0, lSize, false);
    end;
    {$ELSEIF ARM64}
    // Same as StructInfo in BaseABI.pas: the type shared by all fields, or nil. A
    // nested record contributes its own shared type and does not count as the first
    // field. That is how the compiler decides, also where C compilers differ.
    class method SharedType(aType: &Type; aFlatten: Boolean; out aCount: Integer): &Type;
    begin
      aCount := 0;
      var lFirst := true;
      for each lField in InstanceFields(aType) do begin
        var lType := FieldType(lField);
        if aFlatten and IsRecord(lType) then begin
          var lCount: Integer;
          var lShared := SharedType(lType, false, out lCount);
          if assigned(lShared) then begin
            inc(aCount, lCount);
            if lFirst then
              result := lShared
            else if SameType(result, lShared) then
              result := nil;
            continue;
          end;
        end;
        inc(aCount);
        if IsRecord(lType) then
          exit;
        if lFirst then
          result := lType
        else if assigned(result) and not SameType(result, lType) then
          result := nil;
        lFirst := false;
      end;
    end;

    // The fields of nested records too, each in the next register of its kind.
    method AddFields(aType: &Type; aOffset: Integer);
    begin
      for each lField in InstanceFields(aType) do begin
        var lType := FieldType(lField);
        if IsRecord(lType) then
          AddFields(lType, aOffset + lField.InstanceOffset)
        else
          Add(aOffset + lField.InstanceOffset, if lType.IsValueType then lType.SizeOfType else 8, IsFloat(lType));
      end;
    end;

    method Classify(aIndex: Integer; aIsResult: Boolean);
    begin
      var lSize := fType.SizeOfType;
      // Four Doubles are the largest record that travels in registers.
      if lSize > 32 then
        exit;
      var lCount: Integer;
      var lShared := SharedType(fType, true, out lCount);
      if IsFloat(lShared) and (lCount <= 4) then begin
        if aIsResult then
          AddFields(fType, 0)
        else
          for i := 0 to lCount - 1 do
            Add(i * lShared.SizeOfType, lShared.SizeOfType, true);
        exit;
      end;
      if lSize > 16 then
        exit;
      Add(0, if lSize < 8 then lSize else 8, false);
      if lSize > 8 then
        Add(8, lSize - 8, false);
      SlotSize := if assigned(lShared) and (lSize <= 4) then 4 else 8;
      KeepTogether := not assigned(lShared) and (lSize > 8) and (fType <> typeOf(Guid));
    end;
    {$ELSE}
    method Classify(aIndex: Integer; aIsResult: Boolean);
    begin
      var lSize := fType.SizeOfType;
      var lIsGuid := fType = typeOf(Guid);
      if (lSize > 16) or ((aIndex > 4) and not lIsGuid) then
        exit;
      var lFields := InstanceFields(fType);
      {$IF WINDOWS}
      if not aIsResult and ((lFields.Count <> 1) or lIsGuid) then
        exit;
      {$ENDIF}
      for each lField in lFields do
        if IsRecord(FieldType(lField)) then
          exit;

      if lFields.Count = 1 then begin
        Add(0, lSize, IsFloat(lFields[0].Type));
        exit;
      end;
      var lFirst := lFields[0].Type.Code;
      var lSecond := lFields[1].Type.Code;
      if (lFields.Count = 2) and IsFloat(lFields[0].Type) and (lSecond = TypeCodes.Double) then begin
        Add(0, lFields[0].Type.SizeOfType, true);
        Add(8, 8, true);
        ParameterCount := 1;
        exit;
      end;

      // The first eight bytes.
      var lField := 0;
      var lOffset := 0;
      var lFloat := false;
      if lFirst = TypeCodes.Double then begin
        lField := 1;
        lOffset := 8;
        lFloat := true;
      end
      else if (lFirst = TypeCodes.Single) and (lSecond = TypeCodes.Single) then begin
        lField := 2;
        lOffset := 8;
        lFloat := true;
      end
      else begin
        while (lField < lFields.Count) and (lOffset < 8) do begin
          var lType := lFields[lField].Type;
          var lFieldSize := if lType.IsValueType then lType.SizeOfType else 8;
          if lOffset mod lFieldSize <> 0 then
            inc(lOffset, lFieldSize - lOffset mod lFieldSize);
          if lOffset = 8 then
            break;
          inc(lOffset, lFieldSize);
          inc(lField);
        end;
        lFloat := (lField = 1) and (lFirst = TypeCodes.Single);
      end;
      Add(0, if lSize < 8 then lSize else 8, lFloat);
      if lSize <= 8 then
        exit;

      // The rest: one Double, or one or two Singles, use a floating-point register.
      var lLeft := lFields.Count - lField;
      lFloat := (lOffset = 8) and
        (((lLeft = 1) and IsFloat(lFields[lField].Type)) or
         ((lLeft = 2) and (lFields[lField].Type.Code = TypeCodes.Single) and (lFields[lField + 1].Type.Code = TypeCodes.Single)));
      Add(8, lSize - 8, lFloat);
    end;
    {$ENDIF}

  public
    // aIndex is the position among the native parameters, including Self and the
    // address for a result: on x64, records after the fifth one go by address.
    constructor(aType: &Type; aIndex: Integer; aIsResult: Boolean);
    begin
      fType := aType;
      {$IF ARM64}
      SlotSize := 8;
      {$ENDIF}
      Classify(aIndex, aIsResult);
      if ParameterCount = 0 then
        ParameterCount := if ByAddress then 1 else fParts.Count;
    end;

    property Parts: List<FFIRecordPart> read fParts;
    property ByAddress: Boolean read fParts.Count = 0;
    property ParameterCount: Integer read private write;
    {$IF ARM64}
    // Bytes that one part takes on the Darwin stack.
    property SlotSize: Integer read private write;
    // Both parts go to registers, or both to the stack.
    property KeepTogether: Boolean read private write;
    {$ENDIF}

    // Numbers, Boolean, characters and enums are value types too, but always scalar.
    class method IsRecord(aType: &Type): Boolean;
    begin
      exit assigned(aType) and aType.IsValueType and not aType.IsEnum and
        (aType.Code in [TypeCodes.None, TypeCodes.Object]);
    end;

    class method Contents(aValue: Object; aType: &Type): ^Byte;
    begin
      if not assigned(aValue) or (Utilities.IsInstance(aValue, aType.RTTI) = nil) then
        raise new ArgumentException('Argument is not compatible with its parameter type');
      exit ^Byte(InternalCalls.Cast(aValue)) + aType.BoxedDataOffset;
    end;

    // The compiler can also box the number of an enum value.
    class method EnumValue(aValue: Object; aType: &Type): UInt64;
    begin
      if assigned(aValue) and (Utilities.IsInstance(aValue, aType.RTTI) = nil) then
        exit UInt64(Convert.ToInt64(aValue));
      memcpy(@result, Contents(aValue, aType), aType.SizeOfType);
    end;

    class method NewBox(aType: &Type): Object;
    begin
      exit InternalCalls.Cast<Object>(DefaultGC.New(aType.RTTI, aType.SizeOfType + aType.BoxedDataOffset));
    end;

    // Space for the copies of all record arguments that may go by address.
    class method CopySpace(aTypes: array of &Type; aModes: array of ArgumentMode): Integer;
    begin
      for i := 0 to length(aTypes) - 1 do
        if (aModes[i] not in [ArgumentMode.Var, ArgumentMode.Out]) and IsRecord(aTypes[i]) then
          inc(result, (aTypes[i].SizeOfType + 15) and not 15);
    end;

    class method Read(aContents: ^Byte; aPart: FFIRecordPart): UInt64;
    begin
      memcpy(@result, aContents + aPart.Offset, aPart.Size);
    end;

    // Box a result returned in registers.
    method BoxResult(aIntegers, aFloats: array of UInt64): Object;
    begin
      result := NewBox(fType);
      var lContents := Contents(result, fType);
      var lInteger := 0;
      var lFloat := 0;
      for each lPart in fParts do begin
        var lBits: UInt64;
        if lPart.IsFloat then begin
          lBits := aFloats[lFloat];
          inc(lFloat);
        end
        else begin
          lBits := aIntegers[lInteger];
          inc(lInteger);
        end;
        memcpy(lContents + lPart.Offset, @lBits, lPart.Size);
      end;
    end;
  end;
{$ENDIF}

end.
