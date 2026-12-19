namespace RemObjects.Elements.System;

{$IF DARWIN}

uses
  Foundation;

type
  // The Swift continuation may run after the caller has returned or before
  // Await installs its continuation. TaskCompletionSource covers both orders.
  // Boehm keeps the rooted buffer and its result field at stable addresses.
  [Used]
  SwiftTaskAwaiter<T> = public class(IAwaitCompletion)
  private
    fNext: IAwaitCompletion;
    fSource: TaskCompletionSource<T> := new TaskCompletionSource<T>();
    fStorage: T;
    fContext: array of IntPtr;
    fOperation: IntPtr;
    fCaller: Task;
  public
    class method Start(aWords: Integer): SwiftTaskAwaiter<T>;
    begin
      result := new SwiftTaskAwaiter<T>;
      result.fContext := new IntPtr[aWords];
      result.fContext[0] := IntPtr(@result.fStorage);
      ForeignBoehmGC.AddRef(result);
    end;

    class method Context(aOwner: SwiftTaskAwaiter<T>): ^Void;
    begin
      exit @aOwner.fContext[0];
    end;

    // The Swift worker owns the root until it has delivered one result.
    // Do not let an exception cross the Swift continuation boundary.
    class method Complete(aOwner: SwiftTaskAwaiter<T>; aError: NSException);
    begin
      Utilities.RegisterThread;
      try
        if aError <> nil then
          aOwner.fSource.SetException(Exception(IslandWrappedCocoaObject.FromValue(aError)))
        else
          aOwner.fSource.SetResult(aOwner.fStorage);
      finally
        ForeignBoehmGC.Release(aOwner);
        Utilities.UnregisterThread;
      end;
    end;

    // Adopt the +1 returned by swift_task_create before exposing the
    // awaiter. Swift can complete before the compiler installs the caller.
    class method AdoptOperation(aOwner: SwiftTaskAwaiter<T>; aHandle: ^Void);
    begin
      aOwner.fOperation := IntPtr(aHandle);
    end;

    method BindCancellation(aCaller: Task): SwiftTaskAwaiter<T>;
    begin
      if fOperation <> 0 then begin
        fCaller := aCaller;
        fCaller.AttachSwiftOperation(fOperation);
        fOperation := 0;
      end;
      exit self;
    end;

    // Clear the current operation before MoveNext installs a subsequent one.
    // This also covers completion before Await registered its callback.
    method DetachOperation;
    begin
      if fCaller <> nil then begin
        fCaller.DetachSwiftOperation;
        fCaller := nil;
      end
      else if fOperation <> 0 then begin
        SwiftStrong.swift_release(fOperation);
        fOperation := 0;
      end;
    end;

    method &Await(aCompletion: IAwaitCompletion): Boolean;
    begin
      // Island passes the completed object back to MoveNext. The generated
      // state machine expects this awaiter, not the internal Task<T>.
      fNext := aCompletion;
      if fSource.Task.Await(self) then exit true;
      fNext := nil;
      DetachOperation;
      exit false;
    end;

    method moveNext(aState: Object);
    begin
      var next := fNext;
      fNext := nil;
      DetachOperation;
      next.moveNext(self);
    end;

    property &Result: T read fSource.Task.Result;
  end;

  // The String stream yields cumulative snapshots. Copy the Swift text
  // before releasing the optional snapshot box. A nil snapshot marks EOF,
  // which differs from a snapshot containing an empty string.
  [Used]
  SwiftResponseSnapshot = public sealed class
  private
    constructor(aContent: String);
    begin
      content := aContent;
    end;
  public
    property content: String; readonly;

    class method FromContent(aText: ^SwiftString): SwiftResponseSnapshot;
    begin
      if aText = nil then exit nil;
      exit new SwiftResponseSnapshot(aText^.ToString);
    end;
  end;

  SwiftTaskErrors = public static class
  public
    // A throwing entry transfers one owned Swift Error to the runtime.
    // NSError is a native Swift error object on Darwin.
    class method FromException(e: Exception): ^Void;
    begin
      var info := NSDictionary.dictionaryWithObject(CocoaString(e.Message)) forKey('NSLocalizedDescription');
      var error := NSError.errorWithDomain('RemObjects.Elements.Island') code(1) userInfo(info);
      exit ^Void(ObjcStrong.objc_retain(^IntPtr(@error)^));
    end;
  end;

  // A Swift task is a single owned reference. Keep its native representation
  // in the Island object so calls through Handle use the imported Task ABI.
  // The operation has its own root because it can outlive the returned owner.
  // The compiler emits calls to the public helpers after generic expansion.
  [Used]
  SwiftTaskHandle<TTask, T> = public class
  private
    fTask: TTask;
  public
    property Handle: ^TTask read @fTask;

    finalizer;
    begin
      var handle := ^IntPtr(@fTask)^;
      if handle <> 0 then SwiftStrong.swift_release(handle);
    end;

    // Called by the compiler after swift_task_create transfers its +1.
    class method Adopt(aHandle: ^Void): SwiftTaskHandle<TTask,T>;
    begin
      result := new SwiftTaskHandle<TTask,T>;
      ^^Void(@result.fTask)^ := aHandle;
    end;

    class method Capture(aOperation: Func<T>): ^Void;
    begin
      if aOperation = nil then raise new ArgumentNullException('operation');
      ForeignBoehmGC.AddRef(aOperation);
      exit InternalCalls.Cast(aOperation);
    end;

    // Swift supplies uninitialized result storage. Only scalar successes are
    // enabled by the compiler. Never unwind an Island exception through Swift.
    class method Execute(aContext, aResult: ^Void; aThrows: Boolean): ^Void;
    begin
      Utilities.RegisterThread;
      var operation := InternalCalls.Cast<Func<T>>(aContext);
      try
        try
          ^T(aResult)^ := operation();
          result := nil;
        except
          on e: Exception do begin
            if not aThrows then rtl.abort();
            result := SwiftTaskErrors.FromException(e);
          end;
        end;
      finally
        ForeignBoehmGC.Release(operation);
        Utilities.UnregisterThread;
      end;
    end;
  end;

  {$IF not WATCHOS and not TVOS}
  SwiftWrappedCocoaObject = public class(SwiftObject/*, Swift.CustomStringConvertible, Swift.Hashable, Swift.Equatable*/)
  private

    constructor(aValue: CocoaObject);
    begin
      Value := aValue;
    end;

  public

    property Value: CocoaObject; readonly;

    class method FromValue(aValue: CocoaObject): SwiftObject;
    begin
      if aValue = nil then exit nil;
      if aValue is CocoaWrappedSwiftObject then exit CocoaWrappedSwiftObject(aValue).Value;
      if aValue is CocoaWrappedIslandObject then exit SwiftWrappedCocoaObject.FromValue(CocoaWrappedIslandObject(aValue).Value);
      exit new SwiftWrappedCocoaObject(aValue);
    end;

    property description: SwiftString read Value.description() as SwiftString;

    property hashValue: Integer read Value.hash;

    method isEqual(aOther: SwiftObject): Boolean;
    begin
      result := Value.isEqual(coalesce(SwiftWrappedCocoaObject(aOther):Value,
                                       SwiftWrappedIslandObject(aOther):Value));
                                       //aOther));
    end;

    method compareTo(aOther: SwiftObject): NSComparisonResult;
    begin
      if not Value.respondsToSelector(selector(compareTo:)) then
        raise new Exception("Cocoa Object does not implement compareTo:");

      //case aOther type of
        //SwiftWrappedCocoaObject: begin
            ////81175: Darwin: cannot call compareTo: after casting to id
            ////exit id(Value).compareTo(IslandWrappedSwiftObject(aOther).Value);
          //end;
        //SwiftWrappedIslandObject: begin
            ////81175: Darwin: cannot call compareTo: after casting to id
            ////exit id(Value).compareTo(IslandWrappedSwiftObject(aOther).Value);
          //end;
        //else begin
            ////81175: Darwin: cannot call compareTo: after casting to id
            ////exit id(Value).compareTo(IslandWrappedSwiftObject(aOther).Value);
          //end;
      //end;
    end;
  end;

  CocoaWrappedSwiftObject = public class(CocoaObject)
  private

    constructor(aValue: SwiftObject);
    begin
      Value := aValue;
    end;

  public

    property Value: SwiftObject; readonly;

    class method FromValue(aValue: SwiftObject): IslandObject;
    begin
      if aValue = nil then exit nil;
      if aValue is SwiftWrappedCocoaObject then exit SwiftWrappedCocoaObject(aValue).Value;
      if aValue is SwiftWrappedIslandObject then exit CocoaWrappedIslandObject.FromValue(SwiftWrappedIslandObject(aValue).Value);
      result := new CocoaWrappedSwiftObject(aValue);
    end;

    /*
    method description: SwiftString; override;
    begin
      result := Value.description() as SwiftString;
    end;
    */

    method hash: NSUInteger; override;
    begin
      //exit Value.hash;
    end;

    //method isEqual(aOther: CocoaObject): Boolean; override;
    //begin
      //result := Swift.Equatable(Value):isEqual(coalesce(CocoaWrappedSwiftObject(aOther):Value,
                                                        //CocoaWrappedIslandObject(aOther):Value,
                                                        //aOther));
    //end;

    //method compareTo(aOther: CocoaObject): NSComparisonResult; //override;
    //begin
      //if Value is not Swift.Comparable then
        //raise new Exception("Swift Object does not implement Comparable");

      //raise new Exception("Can not compare Swift objects yet.");
      ////case type aOther of
        ////CocoaWrappedSwiftObject: begin
            //////todo: need to figure out how this will work opn Swift objects
          ////end;
        ////CocoaWrappedIslandObject: begin
            //////todo: need to figure out how this will work opn Swift objects
        ////else begin
            //////todo: need to figure out how this will work opn Swift objects
          ////end;
      ////end;
    //end;

  end;
  {$ENDIF}

{$ENDIF}

end.