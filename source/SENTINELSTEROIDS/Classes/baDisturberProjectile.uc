//=============================================================================
// baDisturberProjectile - Sucks things in as it travels, implodes on impact and
// can amplify and redirect a baDisturber secondary beam.
// http://come.to/MrEvil
//=============================================================================
class baDisturberProjectile extends Projectile;


var emitter Wormhole;
var() class<emitter> WormholeClass, CollapseClass;

var int ImplodingCounter;

simulated function PostBeginPlay()
{
	Super.PostBeginPlay();

	if(Instigator != None)
		InstigatorController = Instigator.Controller;

	if(Level.Netmode != NM_DedicatedServer)
	{
		Wormhole = spawn(WormholeClass);
		Wormhole.SetBase(self);
	}

	Velocity = speed * vector(Rotation);

	if(Role == ROLE_Authority)
		SetTimer(0.5, true);
}

function Timer()
{
	if(Instigator == None && InstigatorController.Pawn !=  None)
		Instigator = InstigatorController.Pawn;

	HurtRadius(Damage / 2, DamageRadius / 3, MyDamageType, MomentumTransfer, Location);
}

simulated function ProcessTouch (Actor Other, Vector HitLocation)
{
	Explode(HitLocation, Vect(0,0,1));
}

simulated function Explode(vector HitLocation, vector HitNormal)
{
	BlowUp(HitLocation);
}

simulated function Landed( vector HitNormal )
{
	BlowUp(Location);
}

simulated function HitWall(vector HitNormal, actor Wall)
{
	BlowUp(Location);
}

simulated function BlowUp(vector HitLocation)
{
	Velocity = vect(0, 0, 0);
	SetCollision(false, false, false);
	bProjTarget = false;

	if(LifeSpan > 5)
		LifeSpan = 5;

	if(Wormhole != None)
	{
		WormHole.Emitters[0].ParticlesPerSecond = 0;
		WormHole.Emitters[0].InitialParticlesPerSecond = 0;
	}

	if(Level.Netmode != NM_DedicatedServer)
		spawn(CollapseClass);

	PlaySound(sound'GeneralAmbience.aliendrone1');

	if(Role == ROLE_Authority)
		GotoState('Imploding');
}

simulated function Destroyed()
{
	if(Wormhole != None)
		WormHole.Destroy();

	Super.Destroyed();
}

state Imploding
{
	function Timer()
	{
		if(Instigator == None && InstigatorController.Pawn !=  None)
			Instigator = InstigatorController.Pawn;

		HurtRadius(Damage, DamageRadius, MyDamageType, MomentumTransfer, Location);
		ImplodingCounter++;

		if(ImplodingCounter >= 20)
			Destroy();
	}

}

defaultproperties
{
     WormholeClass=Class'SENTINELSTEROIDS.baDisturberWormhole'
     CollapseClass=Class'SENTINELSTEROIDS.baDisturberWormholeCollapse'
     Speed=800.000000
     MaxSpeed=800.000000
     TossZ=0.000000
     bSwitchToZeroCollision=True
     Damage=20.000000
     DamageRadius=400.000000
     MomentumTransfer=-50000.000000
     MyDamageType=Class'SENTINELSTEROIDS.baDamTypeSentinelDisturber'
     bNetTemporary=False
     AmbientSound=Sound'GeneralAmbience.aliendrone1'
     LifeSpan=100.000000
     SoundVolume=255
     SoundRadius=100.000000
     TransientSoundVolume=0.600000
     CollisionRadius=14.000000
     CollisionHeight=14.000000
     bProjTarget=True
}
