// Positive regression guard for Darwin callback reuse. A nested callback must
// preserve its caller's registration, and the next callback on the same native
// worker must register again after the outer scope releases its registration.
namespace Island.Tests.Shared;

uses RemObjects.Elements.EUnit;

type
  DarwinThreadRegistration = public class(Test)
  private
    [SymbolName('GC_thread_is_registered')]
    class method IsRegistered: Integer; external;

    // Avoid managed allocations and assertions while detached. Even formatting
    // a failure message could implicitly register this pthread and mask the bug.
    class method Worker(aStatus: ^Void): ^Void;
    begin
      result := nil;
      var status := ^Integer(aStatus);
      var initial := IsRegistered();
      for i: Integer := 1 to 32 do begin
        Utilities.RegisterThread;
        if IsRegistered() = 0 then exit;
        if i > 1 then begin
          Utilities.RegisterThread;
          Utilities.UnregisterThread;
        end;
        if IsRegistered() = 0 then exit;
        Utilities.UnregisterThread;
        if IsRegistered() <> initial then exit;
        inc(status^);
      end;

      // A managed allocation registers this worker until pthread exit.
      // Leaving a later callback must preserve the implicit registration.
      var value := new Object;
      Utilities.RegisterThread;
      Utilities.UnregisterThread;
      if (value <> nil) and (IsRegistered() <> 0) then inc(status^);
    end;
  public
    method ReuseNativeWorker;
    begin
      var threadID: rtl.pthread_t;
      var status: Integer := 0;
      Assert.AreEqual(rtl.pthread_create(@threadID, nil, @Worker, @status), 0);
      Assert.AreEqual(rtl.pthread_join(threadID, nil), 0);
      Assert.AreEqual(status, 33);
    end;
  end;
end.
