//-----------------------------------------------------------
//
//-----------------------------------------------------------
class OnsChristmasHat extends Actor;

var vector  HatOffset;
var rotator HatRotation;
var xEmitter Trail;
var bool bTerminate;

replication
{
	reliable if (Role==ROLE_AUTHORITY)
		bTerminate;
}

simulated final function RandSpin(float spinRate)
{
	DesiredRotation = RotRand();
	RotationRate.Yaw = spinRate * 2 *FRand() - spinRate;
	RotationRate.Pitch = spinRate * 2 *FRand() - spinRate;
	RotationRate.Roll = spinRate * 2 *FRand() - spinRate;
}

simulated function PostNetBeginPlay()
{
	super.PostNetBeginPlay();
	Disable('tick');
	RandSpin(125000);
	// A flying-off hat has no owner, so a replicated SpawnTrail() call never reaches a client:
	// clients start the trail themselves (Physics arrives with the hat's first update).
	if ( ( Role < ROLE_Authority ) && ( Physics == PHYS_Falling ) )
		SpawnTrail();
}


final function FlyOff(rotator Dir)
{
	local vector v;

	SetCollision(false,false,false);
	bCollideWorld=True;
	SpawnTrail();
	Lifespan=5;
	SetDrawScale(0.25);

	SetPhysics(PHYS_Falling);
	v = vrand();
	v.Z = 300;
	Velocity = v << Dir;

}

function Tick(float DeltaTime)
{
	local OnsChristmasHat Hat;
	local Pawn P;
	local coords c;

	if (ROLE==ROLE_AUTHORITY)
		{
		if ( bTerminate )
			{
			Disable('tick');
			LifeSpan = 2;
			}
		P = Pawn(Owner);
		if ( P == None )
			{
			// The owner is gone without us seeing it die (gibbed in a standalone game, where the
			// pawn is destroyed in the same frame). Fly off from here instead of hanging in the air.
			if ( !bTerminate )
				{
				Disable('tick');
				Hat = Spawn(class'OnsChristmasHat',none,,Location);
				if ( Hat != None )
					Hat.FlyOff(Rotation);
				Destroy();
				}
			}
		else if ( P.Health <= 0 )
			{
			Disable('tick');
			SetBase(None);
			P.DetachFromBone(self);
			c = P.GetBoneCoords('Head');
			Hat = Spawn(class'OnsChristmasHat',none,,c.origin);
			if ( Hat != None )
				Hat.FlyOff(P.Rotation);
			Destroy();
			}
		}
}

final function AttachTo(Pawn Other)
{
	SetBase(Other);
	Other.AttachToBone(Self,'Head');
	SetRelativeLocation(HatOffset);
	SetRelativeRotation(HatRotation);
	Enable('tick');

}

simulated function SpawnTrail()
{

    if ( Level.NetMode != NM_DedicatedServer )
    {
		Trail = Spawn(class'BloodJet', self,,Location,Rotation);
		if ( Trail != None )
			{
			Trail.LifeSpan = 5;
			Trail.SetPhysics( PHYS_Trailer );
			}
	}
}

defaultproperties
{
     HatOffset=(Y=-15.000000)
     HatRotation=(Yaw=4096)
     DrawType=DT_Mesh
     RemoteRole=ROLE_SimulatedProxy
     Mesh=SkeletalMesh'OnsChristmasOmni.k_SantaHat'
     DrawScale=0.150000
     Skins(0)=Texture'OnsChristmasOmni.SantaHatTex'
     CollisionRadius=8.000000
     CollisionHeight=8.000000
     bFixedRotationDir=True
     Mass=200.000000
}
