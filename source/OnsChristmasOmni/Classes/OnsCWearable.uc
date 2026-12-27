//=============================================================================
// OnsCWearable -- something a player wears (Santa hat, Santa bag).
// Client-side only (never replicated): OnsCClient puts one on every visible player pawn, so
// wearables take no network channels. It comes off and flies away when the player dies.
//=============================================================================
class OnsCWearable extends Actor
	abstract;

var name    WearBone;
var vector  WearOffset;
var rotator WearRotation;
var Pawn    Wearer;		// None once it has come off
var bool    bFlying;	// came off a dead player; it removes itself (LifeSpan)

final function AttachTo(Pawn Other)
{
	Wearer = Other;
	SetBase(Other);
	Other.AttachToBone(self, WearBone);
	SetRelativeLocation(WearOffset);
	SetRelativeRotation(WearRotation);
}

// Called while the wearer is being destroyed, the last moment its health can still be read: script
// sees a destroyed actor as None. Gibbed players are dead and gone within one frame, so OnsCClient's
// timer never sees them dead.
event BaseChange()
{
	if ( !bFlying && Base == None && Wearer != None && ( Wearer.Health <= 0 || Wearer.bTearOff ) )
		FlyOff(Wearer);
}

// Reuses this actor (it already is where the player wore it). Subclasses add the velocity.
function FlyOff(Pawn P)
{
	bFlying = True;
	Wearer = None;
	P.DetachFromBone(self);
	SetBase(None);
	SetCollision(false,false,false);
	bCollideWorld = True;
	bHidden = False;
	LifeSpan = 5;

	DesiredRotation = RotRand();
	RotationRate.Yaw = 250000 * FRand() - 125000;
	RotationRate.Pitch = 250000 * FRand() - 125000;
	RotationRate.Roll = 250000 * FRand() - 125000;

	SetPhysics(PHYS_Falling);
}

defaultproperties
{
     DrawType=DT_Mesh
     RemoteRole=ROLE_None
     CollisionRadius=8.000000
     CollisionHeight=8.000000
     bFixedRotationDir=True
     Mass=200.000000
}
