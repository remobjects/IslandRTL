// Positive control: the attach constructor only marks initialized state; the exported call performs the first GC allocation after LoadLibrary returns.
unit DelayedAllocation;
interface
uses RemObjects.Elements.System;
type
  TDelayedState = public class
  public
    class var Initialized: Boolean;
    class var Saved: Object;
    [GlobalConstructor(201), Used]
    class method Initialize;
    begin
      Initialized := true;
    end;
  end;
[DllExport, SymbolName('DllInitializationProbe'), CallingConvention(CallingConvention.Stdcall)]
method DllInitializationProbe: Integer; public;
implementation
method DllInitializationProbe: Integer;
begin
  if not TDelayedState.Initialized then exit -1;
  TDelayedState.Saved := new Object();
  exit if TDelayedState.Saved <> nil then 1 else 0;
end;
end.
