//-----------------------------------------------------------
//
//-----------------------------------------------------------
class OnsChristmasHat extends Actor;

var vector  HatOffset;
var rotator HatRotation;
var xEmitter Trail;
var bool bTerminate;
var xPawn gxpOwner;

replication
{
	reliable if (Role==ROLE_AUTHORITY)
		bTerminate;
	unreliable if (Role==ROLE_AUTHORITY)
		SpawnTrail;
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
}


function FlyOff(rotator Dir)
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

function tick(float deltatime)
{
	local OnsChristmasHat Hat;
	local coords c;

	super.Tick(DeltaTime);

	if (ROLE==ROLE_AUTHORITY)
		{
		if ( bTerminate )
			{
			Disable('tick');
			LifeSpan = 2;
			}
		if (Owner!=None && Pawn(Owner)!=None )
			{
			if ( Pawn(Owner).Health<=0 )
				{
				Disable('tick');
				SetBase(None);
				Owner.DetachFromBone(self);
				c = Owner.GetBoneCoords('Head');
				Hat = Spawn(class'OnsChristmasHat',none,,c.origin);
				Hat.FlyOff(Owner.Rotation);
				Destroy();
				}
			}
		}
}

function AttachTo(Pawn Other)
{
	SetBase(Other);
	gxpOwner = xPawn(Other);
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
		Trail.LifeSpan = 5;
		Trail.SetPhysics( PHYS_Trailer );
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
