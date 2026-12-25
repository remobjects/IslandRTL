// Guard both orders of RC cleanup. Only the last owner may finalize the
// object, whether it is dropped by RC.Release or by leaving the local scope.
namespace Island.Tests.Shared;
uses RemObjects.Elements.EUnit;

[assembly: LifetimeStrategyOverride(typeOf(RCReleaseTarget), typeOf(RC))]

type
  RCReleaseTarget = assembly class
  public
    class var Finalizations: Integer;

    finalizer;
    begin
      inc(Finalizations);
    end;
  end;

  RC_Lifetime = public class(Test)
  private
    [DisableInlining]
    method Share(var aCopy: RC; aReleaseCopyFirst: Boolean);
    begin
      var lOwner := new RCReleaseTarget;
      // The override makes this local an RC slot. Exercise the public hooks
      // directly since ordinary scope cleanup calls the record finalizer.
      RC.Copy(var aCopy, var ^RC(@lOwner)^);
      if aReleaseCopyFirst then begin
        RC.Release(var aCopy);
        Assert.AreEqual(0, RCReleaseTarget.Finalizations);
      end;
    end;
  public
    method ReleaseLastReference;
    begin
      RCReleaseTarget.Finalizations := 0;
      var lCopy: RC;
      RC.Release(var lCopy);
      Share(var lCopy, true);
      Assert.AreEqual(1, RCReleaseTarget.Finalizations);

      Share(var lCopy, false);
      Assert.AreEqual(1, RCReleaseTarget.Finalizations);
      RC.Release(var lCopy);
      Assert.AreEqual(2, RCReleaseTarget.Finalizations);
      RC.Release(var lCopy);
      Assert.AreEqual(2, RCReleaseTarget.Finalizations);
    end;
  end;
end.
