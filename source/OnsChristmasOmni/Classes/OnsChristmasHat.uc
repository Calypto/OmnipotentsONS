//-----------------------------------------------------------
// Santa hat. Client-side only (never replicated): OnsCHats spawns one on every visible
// player pawn and sends it flying when that pawn dies, so hats take no network channels.
//-----------------------------------------------------------
class OnsChristmasHat extends Actor;

var vector  HatOffset;
var rotator HatRotation;
var Pawn    HatPawn;	// pawn wearing this hat; None once it flies off

final function AttachTo(Pawn Other)
{
	HatPawn = Other;
	SetBase(Other);
	Other.AttachToBone(Self,'Head');
	SetRelativeLocation(HatOffset);
	SetRelativeRotation(HatRotation);
}

// Knocked off the dead pawn's head: reuses this actor (its location is the head already).
final function FlyOff(Pawn P)
{
	local vector v;
	local xEmitter Trail;

	HatPawn = None;
	P.DetachFromBone(self);
	SetBase(None);
	SetCollision(false,false,false);
	bCollideWorld = True;
	bHidden = False;
	LifeSpan = 5;
	SetDrawScale(0.25);

	DesiredRotation = RotRand();
	RotationRate.Yaw = 250000 * FRand() - 125000;
	RotationRate.Pitch = 250000 * FRand() - 125000;
	RotationRate.Roll = 250000 * FRand() - 125000;

	SetPhysics(PHYS_Falling);
	v = VRand();
	v.Z = 300;
	Velocity = v << P.Rotation;

	Trail = Spawn(class'BloodJet', self,, Location, Rotation);
	if ( Trail != None )
	{
		Trail.LifeSpan = 5;
		Trail.SetPhysics(PHYS_Trailer);
	}
}

defaultproperties
{
     HatOffset=(Y=-15.000000)
     HatRotation=(Yaw=4096)
     DrawType=DT_Mesh
     RemoteRole=ROLE_None
     Mesh=SkeletalMesh'OnsChristmasOmni.k_SantaHat'
     DrawScale=0.150000
     Skins(0)=Texture'OnsChristmasOmni.SantaHatTex'
     CollisionRadius=8.000000
     CollisionHeight=8.000000
     bFixedRotationDir=True
     Mass=200.000000
}
