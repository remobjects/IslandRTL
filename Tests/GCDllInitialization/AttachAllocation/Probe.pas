// Positive guard: a managed allocation in a DLL global constructor must finish during process attach without deadlocking the Windows loader.
unit AttachAllocation;
interface
uses RemObjects.Elements.System;
type
  TAttachState = public class
  public
    class var Saved: Object;
    [GlobalConstructor(201), Used]
    class method Initialize;
    begin
      Saved := new Object();
    end;
  end;
[DllExport, SymbolName('DllInitializationProbe'), CallingConvention(CallingConvention.Stdcall)]
method DllInitializationProbe: Integer; public;
implementation
method DllInitializationProbe: Integer;
begin
  exit if TAttachState.Saved <> nil then 1 else 0;
end;
end.
