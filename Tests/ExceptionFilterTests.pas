// Elements: Win32 filters must recover the parent frame from the registration
// end before reading the caught exception or captured locals; test at both opt levels.
// Positive guard: a rejected where filter must propagate to an outer handler instead of looping in the unwinder.
// Positive guard: an incompatible interface catch must propagate the original exception.
// Positive guard: propagation through an enclosing finally block must run that block exactly once.
// A typed catch must compare the full names of distinct type records from different modules.
namespace RemObjects.Elements.Island.Tests;

uses
  RemObjects.Elements.EUnit;

type
  ITransient = interface
    property Retryable: Boolean read;
  end;

  ExceptionFilterTests = public class(Test)
  private
    // Parameters keep these throwing helpers out of EUnit test discovery.
    [DisableInlining]
    method RaiseWithNonMatchingWhereFilter(aMessage: String);
    begin
      try
        raise new Exception(aMessage);
      except
        on E: Exception where E.Message.Contains('network') do
          Assert.Fail('A non-matching where filter must not enter its handler.');
      end;
    end;

    [DisableInlining]
    method RaiseWithNonMatchingInterfaceType(aMessage: String);
    begin
      try
        raise new Exception(aMessage);
      except
        on E: ITransient do
          Assert.Fail('An incompatible interface catch must not enter its handler.');
      end;
    end;

    [DisableInlining]
    method RaiseWithNonMatchingFilterAndFinally(var aFinallyCount: Integer);
    begin
      try
        try
          raise new Exception('disk full');
        except
          on E: Exception where E.Message.Contains('network') do
            Assert.Fail('A non-matching filter must not enter its handler.');
        end;
      finally
        inc(aFinallyCount);
      end;
    end;

  public
    method ExceptionTypeMatchesAcrossModules;
    begin
      // A library can emit a second copy of the same type information.
      var lException := new Exception('type check');
      var lCopy := ^^IslandTypeInfo(InternalCalls.Cast(lException))^^;
      Assert.IsTrue(assigned(Utilities.IsInstance(lException, @lCopy)));

      // Keep both hashes and the first byte identical. Only the name differs.
      var lExt := lCopy.Ext^;
      var lPrefix: array [0..1] of AnsiChar;
      lPrefix[0] := lExt.Name^;
      lPrefix[1] := #0;
      lExt.Name := @lPrefix[0];
      lCopy.Ext := @lExt;
      Assert.IsFalse(assigned(Utilities.IsInstance(lException, @lCopy)));
    end;

    // Positive guard: localrecover must use this method's frame, not the throw
    // site's exception context, for both the catch object and captured locals.
    method AcceptedFilterReadsParentLocals;
    begin
      var lPrefix := 'network';
      var lCount := 0;
      for i := 0 to 15 do begin
        var lExpected := i + 10;
        var lCaught: Exception := nil;
        try
          RaiseWithNonMatchingWhereFilter('disk full');
        except
          on e: Exception where (lExpected = i + 10) and (lPrefix = 'network') and (e.Message = 'disk full') do begin
            lCaught := e;
            inc(lCount);
          end;
        end;
        Assert.IsTrue(assigned(lCaught));
      end;
      Assert.AreEqual(16, lCount);
    end;

    method RejectedFilterRunsFinallyBeforeOuterHandler;
    begin
      var lFinallyCount := 0;
      var lCaught: Exception := nil;
      try
        RaiseWithNonMatchingFilterAndFinally(var lFinallyCount);
      except
        on E: Exception do lCaught := E;
      end;
      Assert.IsTrue(assigned(lCaught), 'The outer handler must receive the filtered exception.');
      Assert.AreEqual('disk full', lCaught.Message);
      Assert.AreEqual(1, lFinallyCount);
    end;

    method NonMatchingWhereFilterReachesOuterHandler;
    begin
      var lCaught: Exception := nil;
      try
        RaiseWithNonMatchingWhereFilter('disk full');
      except
        on E: Exception do
          lCaught := E;
      end;

      Assert.IsTrue(assigned(lCaught), 'The outer handler must receive the filtered exception.');
      Assert.AreEqual('disk full', lCaught.Message);
    end;

    method NonMatchingInterfaceTypeReachesOuterHandler;
    begin
      var lCaught: Exception := nil;
      try
        RaiseWithNonMatchingInterfaceType('plain');
      except
        on E: Exception do
          lCaught := E;
      end;

      Assert.IsTrue(assigned(lCaught), 'The outer handler must receive the incompatible exception.');
      Assert.AreEqual('plain', lCaught.Message);
    end;
  end;

end.
