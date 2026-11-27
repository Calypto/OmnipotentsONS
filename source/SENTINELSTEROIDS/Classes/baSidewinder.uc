//=============================================================================
// flaksbaHELL
//=============================================================================
class baSidewinder extends ONSAttackCraftMissle;

var NewRedeemerTrail trail;
var xemitter Glow;

simulated function PostBeginPlay()
{
	local PlayerController PC;

	if ( !PhysicsVolume.bWaterVolume && (Level.NetMode != NM_DedicatedServer) )
	{
		PC = Level.GetLocalPlayerController();
		if ( (PC.ViewTarget != None) && VSize(PC.ViewTarget.Location - Location) < 6000 )
			Trail = Spawn(class'NewRedeemerTrail',self);
		Glow = Spawn(class'baRipperTrail', self);
	}

	Super.PostBeginPlay();
//	Velocity = Vector(Rotation) * Speed;
//	R = Rotation;
//	R.Roll = 32768;
//	SetRotation(R);
//	Velocity.z += TossZ;
//	initialDir = Velocity;
}

simulated function destroyed()
{
	if ( glow != None )
		Glow.mREGEN=False;
	Super.Destroyed();
}


simulated function ProcessTouch(Actor Other, Vector HitLocation)
{
	if ( Other != Instigator )
	{
		SpawnEffects(HitLocation, -1 * Normal(Velocity) );
		Explode(HitLocation,Normal(HitLocation-Other.Location));
	}
}

simulated function SpawnEffects( vector HitLocation, vector HitNormal )
{
	local PlayerController PC;

	PlaySound (Sound'WeaponSounds.BExplosion1',,3*TransientSoundVolume);
	if ( EffectIsRelevant(Location,false) )
	{
		PC = Level.GetLocalPlayerController();
		if ( (PC.ViewTarget != None) && VSize(PC.ViewTarget.Location - Location) < 3000 )
			spawn(class'FlakExplosion',,,HitLocation + HitNormal*16 );
		spawn(class'FlashExplosion',,,HitLocation + HitNormal*16 );
		spawn(class'RocketSmokeRing',,,HitLocation + HitNormal*16, rotator(HitNormal) );
		if ( (ExplosionDecal != None) && (Level.NetMode != NM_DedicatedServer) )
			Spawn(ExplosionDecal,self,,HitLocation, rotator(-HitNormal));
	}
}

simulated function Landed( vector HitNormal )
{
	SpawnEffects( Location, HitNormal );
	Explode(Location,HitNormal);
}

simulated function HitWall (vector HitNormal, actor Wall)
{
	Landed(HitNormal);
}

simulated function Explode(vector HitLocation, vector HitNormal)
{
	local vector start;
    local rotator rot;
    local int i;
    local ShockProjectile NewChunk;

	start = Location + 10 * HitNormal;
	if ( Role == ROLE_Authority )
	{
		HurtRadius(damage, 220, MyDamageType, MomentumTransfer, HitLocation);
		for (i=0; i<6; i++)
		{
			rot = Rotation;
			rot.yaw += FRand()*32000-16000;
			rot.pitch += FRand()*32000-16000;
			rot.roll += FRand()*32000-16000;
			NewChunk = Spawn( class 'ShockProjectile',, '', Start, rot);
		}
	}
    Destroy();
    trail.Destroy();
    glow.Destroy();
}

defaultproperties
{
     Speed=1200.000000
     Damage=90.000000
     MomentumTransfer=75000.000000
     ExplosionDecal=Class'XEffects.ShockAltDecal'
     StaticMesh=StaticMesh'WeaponStaticMesh.RedeemerMissile'
     CullDistance=4000.000000
     Physics=PHYS_Falling
     AmbientSound=Sound'WeaponSounds.BaseProjectileSounds.BFlakCannonProjectile'
     LifeSpan=6.000000
     DrawScale=0.600000
     AmbientGlow=100
     bProjTarget=True
     ForceRadius=60.000000
}
