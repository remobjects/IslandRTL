// Negative regression guards: MethodInfo.Invoke passed the address of the boxed object
// instead of a record's contents, and read a returned record as an object reference. The
// method received wrong values or the program crashed; x86 raised an assertion. Every record shape here uses
// different registers on some target. Each one is checked as the first argument, after the
// registers are used up, as a result, and with Self, against the same direct call.
namespace Island.Tests.Shared;

uses RemObjects.Elements.EUnit;

{$IF (X86_64 OR __x86_64__ OR ARM64 OR i386) AND NOT ANDROID}
type
  RecordColor = public enum (Red, Green, Blue);

  RecordOneInteger = public record
  public
    A: Int32;
    class method Create: RecordOneInteger;
    begin
      result.A := 3;
    end;
    method ToString: String; override;
    begin
      exit A.ToString;
    end;
  end;

  RecordOneByte = public record
  public
    A: Byte;
    class method Create: RecordOneByte;
    begin
      result.A := 200;
    end;
    method ToString: String; override;
    begin
      exit A.ToString;
    end;
  end;

  RecordOneSingle = public record
  public
    A: Single;
    class method Create: RecordOneSingle;
    begin
      result.A := 1.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString;
    end;
  end;

  RecordOneDouble = public record
  public
    A: Double;
    class method Create: RecordOneDouble;
    begin
      result.A := 1.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString;
    end;
  end;

  RecordOneString = public record
  public
    A: String;
    class method Create: RecordOneString;
    begin
      result.A := 'p';
    end;
    method ToString: String; override;
    begin
      exit A;
    end;
  end;

  RecordTwoIntegers = public record
  public
    A: Int32;
    B: Int32;
    class method Create: RecordTwoIntegers;
    begin
      result.A := 3;
      result.B := 4;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordThreeIntegers = public record
  public
    A: Int32;
    B: Int32;
    C: Int32;
    class method Create: RecordThreeIntegers;
    begin
      result.A := 3;
      result.B := 4;
      result.C := 5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordTwoStrings = public record
  public
    A: String;
    B: String;
    class method Create: RecordTwoStrings;
    begin
      result.A := 'p';
      result.B := 'q';
    end;
    method ToString: String; override;
    begin
      exit A + ' ' + B;
    end;
  end;

  RecordIntegerString = public record
  public
    A: Int32;
    B: String;
    class method Create: RecordIntegerString;
    begin
      result.A := 3;
      result.B := 'q';
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B;
    end;
  end;

  RecordTwoInt64 = public record
  public
    A: Int64;
    B: Int64;
    class method Create: RecordTwoInt64;
    begin
      result.A := 11;
      result.B := 12;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordThreeInt64 = public record
  public
    A: Int64;
    B: Int64;
    C: Int64;
    class method Create: RecordThreeInt64;
    begin
      result.A := 11;
      result.B := 12;
      result.C := 13;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordTwoSingles = public record
  public
    A: Single;
    B: Single;
    class method Create: RecordTwoSingles;
    begin
      result.A := 1.5;
      result.B := 2.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordThreeSingles = public record
  public
    A: Single;
    B: Single;
    C: Single;
    class method Create: RecordThreeSingles;
    begin
      result.A := 1.5;
      result.B := 2.5;
      result.C := 3.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordFourSingles = public record
  public
    A: Single;
    B: Single;
    C: Single;
    D: Single;
    class method Create: RecordFourSingles;
    begin
      result.A := 1.5;
      result.B := 2.5;
      result.C := 3.5;
      result.D := 4.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString + ' ' + D.ToString;
    end;
  end;

  RecordTwoDoubles = public record
  public
    A: Double;
    B: Double;
    class method Create: RecordTwoDoubles;
    begin
      result.A := 1.25;
      result.B := 2.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordFourDoubles = public record
  public
    A: Double;
    B: Double;
    C: Double;
    D: Double;
    class method Create: RecordFourDoubles;
    begin
      result.A := 1.25;
      result.B := 2.25;
      result.C := 3.25;
      result.D := 4.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString + ' ' + D.ToString;
    end;
  end;

  RecordSingleDouble = public record
  public
    A: Single;
    B: Double;
    class method Create: RecordSingleDouble;
    begin
      result.A := 1.5;
      result.B := 2.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordInt64Double = public record
  public
    A: Int64;
    B: Double;
    class method Create: RecordInt64Double;
    begin
      result.A := 11;
      result.B := 2.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordDoubleInt64 = public record
  public
    A: Double;
    B: Int64;
    class method Create: RecordDoubleInt64;
    begin
      result.A := 1.25;
      result.B := 12;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordIntegerDouble = public record
  public
    A: Int32;
    B: Double;
    class method Create: RecordIntegerDouble;
    begin
      result.A := 3;
      result.B := 2.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordSingleInteger = public record
  public
    A: Single;
    B: Int32;
    class method Create: RecordSingleInteger;
    begin
      result.A := 1.5;
      result.B := 4;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordSingleInt64 = public record
  public
    A: Single;
    B: Int64;
    class method Create: RecordSingleInt64;
    begin
      result.A := 1.5;
      result.B := 12;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordTwoIntegersSingle = public record
  public
    A: Int32;
    B: Int32;
    C: Single;
    class method Create: RecordTwoIntegersSingle;
    begin
      result.A := 3;
      result.B := 4;
      result.C := 3.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordSingleIntegerSingle = public record
  public
    A: Single;
    B: Int32;
    C: Single;
    class method Create: RecordSingleIntegerSingle;
    begin
      result.A := 1.5;
      result.B := 4;
      result.C := 3.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordByteInt16Byte = public record
  public
    A: Byte;
    B: Int16;
    C: Byte;
    class method Create: RecordByteInt16Byte;
    begin
      result.A := 200;
      result.B := -6;
      result.C := 202;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordInt64IntegerSingle = public record
  public
    A: Int64;
    B: Int32;
    C: Single;
    class method Create: RecordInt64IntegerSingle;
    begin
      result.A := 11;
      result.B := 4;
      result.C := 3.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordDoubleTwoSingles = public record
  public
    A: Double;
    B: Single;
    C: Single;
    class method Create: RecordDoubleTwoSingles;
    begin
      result.A := 1.25;
      result.B := 2.5;
      result.C := 3.5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordColorIntegers = public record
  public
    A: RecordColor;
    B: Int32;
    C: Int32;
    class method Create: RecordColorIntegers;
    begin
      result.A := RecordColor.Blue;
      result.B := 4;
      result.C := 5;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString + ' ' + C.ToString;
    end;
  end;

  RecordNestedIntegers = public record
  public
    A: RecordTwoIntegers;
    B: Int32;
    class method Create: RecordNestedIntegers;
    begin
      result.A := RecordTwoIntegers.Create;
      result.B := 4;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordNestedDoubles = public record
  public
    A: RecordTwoDoubles;
    B: Double;
    class method Create: RecordNestedDoubles;
    begin
      result.A := RecordTwoDoubles.Create;
      result.B := 2.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordNestedInteger = public record
  public
    A: RecordOneInteger;
    B: Double;
    class method Create: RecordNestedInteger;
    begin
      result.A := RecordOneInteger.Create;
      result.B := 2.25;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordSingleNested = public record
  public
    A: Single;
    B: RecordOneSingle;
    class method Create: RecordSingleNested;
    begin
      result.A := 1.5;
      result.B := RecordOneSingle.Create;
    end;
    method ToString: String; override;
    begin
      exit A.ToString + ' ' + B.ToString;
    end;
  end;

  RecordFinalized = public record
  public
    class var Finalized: Integer;
    A, B, C: Int64;
    finalizer;
    begin
      inc(Finalized);
    end;
  end;

  {$IF i386}
  RecordPointerField = public record
  public
    A: ^Int32;
    B: Int32;
    C: array[0..2] of Byte;
  end;
  {$ENDIF}

  ReflectionRecordCalls = public static class
  public
    class method Find(aType: &Type; aName: String): MethodInfo;
    begin
      for each lMethod in aType.Methods do
        if lMethod.Name = aName then
          exit lMethod;
      raise new Exception('No method ' + aName);
    end;
  end;

  // The compiler generates these methods again for every record type.
  ReflectionRecordCase<T> = public class
  private
    fName: String := 'self';
  public
    [DisableInlining]
    class method Take(aValue: T; aLast: Integer): String;
    begin
      exit aValue.ToString + ' ' + aLast.ToString;
    end;

    // The first record starts after four arguments, and the others find the registers full.
    [DisableInlining]
    class method TakeLate(a: Integer; b: Double; c, d: Integer; aValue: T; e: Double; aSecond: T; f, g, h, i: Integer; aThird: T; aLast: Integer): String;
    begin
      exit a.ToString + ' ' + b.ToString + ' ' + c.ToString + ' ' + d.ToString + ' ' + aValue.ToString + ' ' + e.ToString + ' ' + aSecond.ToString + ' ' +
        f.ToString + ' ' + g.ToString + ' ' + h.ToString + ' ' + i.ToString + ' ' + aThird.ToString + ' ' + aLast.ToString;
    end;

    [DisableInlining]
    class method TakeMany(a, b, c, d, e: T; aLast: Integer): String;
    begin
      exit a.ToString + ' ' + b.ToString + ' ' + c.ToString + ' ' + d.ToString + ' ' + e.ToString + ' ' + aLast.ToString;
    end;

    [DisableInlining]
    class method Give(aNumber: Integer; aValue: T): T;
    begin
      if aNumber = 5 then
        result := aValue;
    end;

    [DisableInlining]
    method Return(aValue: T; aLast: Integer): T;
    begin
      if (fName = 'self') and (aLast = 6) then
        result := aValue;
    end;

    class method CheckArguments(aValue: T);
    begin
      var lType := typeOf(ReflectionRecordCase<T>);
      var lValue: Object := aValue;
      Assert.AreEqual(String(ReflectionRecordCalls.Find(lType, 'Take').Invoke(nil, [lValue, 9])), Take(aValue, 9));
      Assert.AreEqual(String(ReflectionRecordCalls.Find(lType, 'TakeLate').Invoke(nil, [1, 2.5, 3, 4, lValue, 5.5, lValue, 6, 7, 8, 9, lValue, 10])),
        TakeLate(1, 2.5, 3, 4, aValue, 5.5, aValue, 6, 7, 8, 9, aValue, 10));
      Assert.AreEqual(String(ReflectionRecordCalls.Find(lType, 'TakeMany').Invoke(nil, [lValue, lValue, lValue, lValue, lValue, 7])),
        TakeMany(aValue, aValue, aValue, aValue, aValue, 7));
    end;

    class method CheckResults(aValue: T);
    begin
      var lType := typeOf(ReflectionRecordCase<T>);
      var lValue: Object := aValue;
      // The direct calls also keep the methods, which nothing else refers to.
      Assert.AreEqual(Give(5, aValue).ToString, aValue.ToString);
      var lGiven := ReflectionRecordCalls.Find(lType, 'Give').Invoke(nil, [5, lValue]);
      Assert.IsTrue(lGiven is T);
      Assert.AreEqual(lGiven.ToString, aValue.ToString);
      Assert.AreEqual(new ReflectionRecordCase<T>().Return(aValue, 6).ToString, aValue.ToString);
      var lReturned := ReflectionRecordCalls.Find(lType, 'Return').Invoke(new ReflectionRecordCase<T>, [lValue, 6]);
      Assert.IsTrue(lReturned is T);
      Assert.AreEqual(lReturned.ToString, aValue.ToString);
    end;
  end;

  ReflectionRecords = public class(Test)
  private
    class method Call(aName: String; aArguments: array of Object): Object;
    begin
      exit ReflectionRecordCalls.Find(typeOf(ReflectionRecords), aName).Invoke(nil, aArguments);
    end;

  public
    method OneInteger;
    begin
      ReflectionRecordCase<RecordOneInteger>.CheckArguments(RecordOneInteger.Create);
      ReflectionRecordCase<RecordOneInteger>.CheckResults(RecordOneInteger.Create);
    end;

    method OneByte;
    begin
      ReflectionRecordCase<RecordOneByte>.CheckArguments(RecordOneByte.Create);
      ReflectionRecordCase<RecordOneByte>.CheckResults(RecordOneByte.Create);
    end;

    method OneSingle;
    begin
      ReflectionRecordCase<RecordOneSingle>.CheckArguments(RecordOneSingle.Create);
      ReflectionRecordCase<RecordOneSingle>.CheckResults(RecordOneSingle.Create);
    end;

    method OneDouble;
    begin
      ReflectionRecordCase<RecordOneDouble>.CheckArguments(RecordOneDouble.Create);
      ReflectionRecordCase<RecordOneDouble>.CheckResults(RecordOneDouble.Create);
    end;

    method OneString;
    begin
      ReflectionRecordCase<RecordOneString>.CheckArguments(RecordOneString.Create);
      ReflectionRecordCase<RecordOneString>.CheckResults(RecordOneString.Create);
    end;

    method TwoIntegers;
    begin
      ReflectionRecordCase<RecordTwoIntegers>.CheckArguments(RecordTwoIntegers.Create);
      ReflectionRecordCase<RecordTwoIntegers>.CheckResults(RecordTwoIntegers.Create);
    end;

    method ThreeIntegers;
    begin
      ReflectionRecordCase<RecordThreeIntegers>.CheckArguments(RecordThreeIntegers.Create);
      ReflectionRecordCase<RecordThreeIntegers>.CheckResults(RecordThreeIntegers.Create);
    end;

    method TwoStrings;
    begin
      ReflectionRecordCase<RecordTwoStrings>.CheckArguments(RecordTwoStrings.Create);
      ReflectionRecordCase<RecordTwoStrings>.CheckResults(RecordTwoStrings.Create);
    end;

    method IntegerString;
    begin
      ReflectionRecordCase<RecordIntegerString>.CheckArguments(RecordIntegerString.Create);
      ReflectionRecordCase<RecordIntegerString>.CheckResults(RecordIntegerString.Create);
    end;

    method TwoInt64;
    begin
      ReflectionRecordCase<RecordTwoInt64>.CheckArguments(RecordTwoInt64.Create);
      ReflectionRecordCase<RecordTwoInt64>.CheckResults(RecordTwoInt64.Create);
    end;

    method ThreeInt64;
    begin
      ReflectionRecordCase<RecordThreeInt64>.CheckArguments(RecordThreeInt64.Create);
      ReflectionRecordCase<RecordThreeInt64>.CheckResults(RecordThreeInt64.Create);
    end;

    method TwoSingles;
    begin
      ReflectionRecordCase<RecordTwoSingles>.CheckArguments(RecordTwoSingles.Create);
      ReflectionRecordCase<RecordTwoSingles>.CheckResults(RecordTwoSingles.Create);
    end;

    method ThreeSingles;
    begin
      ReflectionRecordCase<RecordThreeSingles>.CheckArguments(RecordThreeSingles.Create);
      ReflectionRecordCase<RecordThreeSingles>.CheckResults(RecordThreeSingles.Create);
    end;

    method FourSingles;
    begin
      ReflectionRecordCase<RecordFourSingles>.CheckArguments(RecordFourSingles.Create);
      ReflectionRecordCase<RecordFourSingles>.CheckResults(RecordFourSingles.Create);
    end;

    method TwoDoubles;
    begin
      ReflectionRecordCase<RecordTwoDoubles>.CheckArguments(RecordTwoDoubles.Create);
      ReflectionRecordCase<RecordTwoDoubles>.CheckResults(RecordTwoDoubles.Create);
    end;

    method FourDoubles;
    begin
      ReflectionRecordCase<RecordFourDoubles>.CheckArguments(RecordFourDoubles.Create);
      ReflectionRecordCase<RecordFourDoubles>.CheckResults(RecordFourDoubles.Create);
    end;

    method SingleDouble;
    begin
      ReflectionRecordCase<RecordSingleDouble>.CheckArguments(RecordSingleDouble.Create);
      ReflectionRecordCase<RecordSingleDouble>.CheckResults(RecordSingleDouble.Create);
    end;

    method Int64Double;
    begin
      ReflectionRecordCase<RecordInt64Double>.CheckArguments(RecordInt64Double.Create);
      ReflectionRecordCase<RecordInt64Double>.CheckResults(RecordInt64Double.Create);
    end;

    method DoubleInt64;
    begin
      ReflectionRecordCase<RecordDoubleInt64>.CheckArguments(RecordDoubleInt64.Create);
      ReflectionRecordCase<RecordDoubleInt64>.CheckResults(RecordDoubleInt64.Create);
    end;

    method IntegerDouble;
    begin
      ReflectionRecordCase<RecordIntegerDouble>.CheckArguments(RecordIntegerDouble.Create);
      ReflectionRecordCase<RecordIntegerDouble>.CheckResults(RecordIntegerDouble.Create);
    end;

    method SingleInteger;
    begin
      ReflectionRecordCase<RecordSingleInteger>.CheckArguments(RecordSingleInteger.Create);
      ReflectionRecordCase<RecordSingleInteger>.CheckResults(RecordSingleInteger.Create);
    end;

    method SingleInt64;
    begin
      ReflectionRecordCase<RecordSingleInt64>.CheckArguments(RecordSingleInt64.Create);
      ReflectionRecordCase<RecordSingleInt64>.CheckResults(RecordSingleInt64.Create);
    end;

    method TwoIntegersSingle;
    begin
      ReflectionRecordCase<RecordTwoIntegersSingle>.CheckArguments(RecordTwoIntegersSingle.Create);
      ReflectionRecordCase<RecordTwoIntegersSingle>.CheckResults(RecordTwoIntegersSingle.Create);
    end;

    method SingleIntegerSingle;
    begin
      ReflectionRecordCase<RecordSingleIntegerSingle>.CheckArguments(RecordSingleIntegerSingle.Create);
      ReflectionRecordCase<RecordSingleIntegerSingle>.CheckResults(RecordSingleIntegerSingle.Create);
    end;

    method ByteInt16Byte;
    begin
      ReflectionRecordCase<RecordByteInt16Byte>.CheckArguments(RecordByteInt16Byte.Create);
      ReflectionRecordCase<RecordByteInt16Byte>.CheckResults(RecordByteInt16Byte.Create);
    end;

    method Int64IntegerSingle;
    begin
      ReflectionRecordCase<RecordInt64IntegerSingle>.CheckArguments(RecordInt64IntegerSingle.Create);
      ReflectionRecordCase<RecordInt64IntegerSingle>.CheckResults(RecordInt64IntegerSingle.Create);
    end;

    method DoubleTwoSingles;
    begin
      ReflectionRecordCase<RecordDoubleTwoSingles>.CheckArguments(RecordDoubleTwoSingles.Create);
      ReflectionRecordCase<RecordDoubleTwoSingles>.CheckResults(RecordDoubleTwoSingles.Create);
    end;

    method ColorIntegers;
    begin
      ReflectionRecordCase<RecordColorIntegers>.CheckArguments(RecordColorIntegers.Create);
      ReflectionRecordCase<RecordColorIntegers>.CheckResults(RecordColorIntegers.Create);
    end;

    method NestedIntegers;
    begin
      ReflectionRecordCase<RecordNestedIntegers>.CheckArguments(RecordNestedIntegers.Create);
      ReflectionRecordCase<RecordNestedIntegers>.CheckResults(RecordNestedIntegers.Create);
    end;

    method NestedDoubles;
    begin
      ReflectionRecordCase<RecordNestedDoubles>.CheckArguments(RecordNestedDoubles.Create);
      ReflectionRecordCase<RecordNestedDoubles>.CheckResults(RecordNestedDoubles.Create);
    end;

    method NestedInteger;
    begin
      ReflectionRecordCase<RecordNestedInteger>.CheckArguments(RecordNestedInteger.Create);
      ReflectionRecordCase<RecordNestedInteger>.CheckResults(RecordNestedInteger.Create);
    end;

    method SingleNested;
    begin
      ReflectionRecordCase<RecordSingleNested>.CheckArguments(RecordSingleNested.Create);
      ReflectionRecordCase<RecordSingleNested>.CheckResults(RecordSingleNested.Create);
    end;


    [Used, DisableInlining]
    class method Change(aValue: RecordTwoStrings; aLarge: RecordThreeInt64): String;
    begin
      aValue.A := aValue.A + '!';
      aLarge.A := aLarge.A + 1;
      exit aValue.A + aLarge.A.ToString;
    end;

    // Positive guard: a method that changes its parameter must not change the caller's box.
    method ChangedParameter;
    begin
      var lText: Object := RecordTwoStrings.Create;
      var lLarge: Object := RecordThreeInt64.Create;
      Assert.AreEqual(String(Call('Change', [lText, lLarge])), 'p!12');
      Assert.AreEqual(lText.ToString, 'p q');
      Assert.AreEqual(lLarge.ToString, '11 12 13');
    end;

    [Used, DisableInlining]
    class method ReadFinalized(aValue: RecordFinalized): Int64;
    begin
      exit aValue.A + aValue.B + aValue.C;
    end;

    // Positive guard: passing a record must not finalize it more often than the same
    // direct call. The caller's box still owns what the record refers to.
    method FinalizedRecord;
    begin
      var lValue: RecordFinalized;
      lValue.A := 1;
      lValue.B := 2;
      lValue.C := 3;
      var lBox: Object := lValue;
      RecordFinalized.Finalized := 0;
      ReadFinalized(lValue);
      var lExpected := RecordFinalized.Finalized;
      RecordFinalized.Finalized := 0;
      Assert.AreEqual(Int64(Call('ReadFinalized', [lBox])), Int64(6));
      Assert.AreEqual(RecordFinalized.Finalized, lExpected);
    end;

    [Used, DisableInlining]
    class method NextColor(aColor: RecordColor): RecordColor;
    begin
      exit if aColor = RecordColor.Green then RecordColor.Blue else RecordColor.Red;
    end;

    // Enum results, and enum arguments outside Windows, were read as references too.
    method EnumValues;
    begin
      Assert.IsTrue(RecordColor(Call('NextColor', [RecordColor.Green])) = RecordColor.Blue);
    end;

    [Used, DisableInlining]
    class method SameGuid(a: Integer; aGuid: Guid; b, c, d: Integer; aSecond: Guid): Guid;
    begin
      if aGuid = aSecond then
        result := aGuid;
    end;

    // The compiler has a separate rule for Guid.
    method GuidValues;
    begin
      var lGuid := Guid.Parse('{01020304-0506-0708-090A-0B0C0D0E0F10}');
      Assert.IsTrue(Guid(Call('SameGuid', [1, lGuid, 2, 3, 4, lGuid])) = lGuid);
    end;

    [Used, DisableInlining]
    class method SwapPair(aPair: tuple of (Integer, String)): tuple of (String, Integer);
    begin
      exit (aPair[1], aPair[0]);
    end;

    method TupleValues;
    begin
      var lPair: tuple of (Integer, String) := (4, 'four');
      var lSwapped := Tuple<String, Integer>(Call('SwapPair', [lPair]));
      Assert.AreEqual(lSwapped[0], 'four');
      Assert.AreEqual(lSwapped[1], 4);
    end;

    {$IF i386}
    [Used, DisableInlining]
    class method ReadPointer(aFirst: Int32; aValue: RecordPointerField; aLast: Int32): Int32;
    begin
      exit aFirst + aValue.A^ + aValue.B + aValue.C[2] + aLast;
    end;

    // Positive guard: reflection does not know the types of pointer and static array fields.
    // On x86 they do not change how the record is passed, so the call must still work.
    method FieldsWithoutTypeInformation;
    begin
      var lNumber: Int32 := 20;
      var lValue: RecordPointerField;
      lValue.A := @lNumber;
      lValue.B := 300;
      lValue.C[2] := 4;
      Assert.AreEqual(Int32(Call('ReadPointer', [1000, lValue, 50000])), 51324);
    end;
    {$ENDIF}

    // Negative guard: reject a value of another type before the method runs, instead of
    // reading it as if it were the record.
    method WrongArgument;
    begin
      Assert.Throws(-> Call('Change', ['text', RecordThreeInt64.Create]));
      Assert.Throws(-> Call('Change', [nil, RecordThreeInt64.Create]));
      Assert.Throws(-> Call('Change', [RecordThreeInt64.Create, RecordThreeInt64.Create]));
    end;
  end;
{$ENDIF}

end.
