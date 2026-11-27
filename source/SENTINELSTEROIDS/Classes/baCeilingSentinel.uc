//=============================================================================
// CeilingSentinel - Latches on to the ceiling and shoots at things.
// http://come.to/MrEvil
//=============================================================================
class baCeilingSentinel extends baSentinel
	placeable;

var baSentinelBase CannonBase;

simulated function PostBeginPlay()
{
	Super.PostBeginPlay();

	if(Level.NetMode != NM_DedicatedServer)
	{
	    setPhysics(PHYS_None);
		CannonBase = Spawn(class'baSentinelBase');
		CannonBase.SetBase(self);
	}
}

simulated function RotateCannon()
{
	local rotator PitchBoneRot, YawBoneRot;

	YawBoneRot.Yaw = CurrentAim.Roll;
	PitchBoneRot.Yaw = CurrentAim.Yaw;
	SetRotation(YawBoneRot);
	SetBoneRotation('Bone_pivot02', PitchBoneRot, 0, 1);
}

//function JumpOffPawn(){}

simulated event Destroyed()
{
	if(CannonBase != None)
		CannonBase.Destroy();

	Super.Destroyed();
}

simulated function bool AllowUpgrade(class<baSentinelUpgrade> NewUpgradeClass)
{
	if(!NewUpgradeClass.Default.bFitsCeiling)
		return false;

	return Super.AllowUpgrade(NewUpgradeClass);
}

defaultproperties
{
     maxPitch=4096.000000
     MinPitch=-12288.000000
     AimAhead=0.900000
     MaxAimError=1024.000000
     SensorAngle=143.000000
     ShadowDir=(Z=-3.000000)
     TeamMarkerOffset=(Z=-20.000000)
     DefaultWeaponClass=Class'SENTINELSTEROIDS.baSentinelPulseSmall'
     HearingThreshold=5000.000000
     SightRadius=9000.000000
     PeripheralVision=-0.800000
     BaseEyeHeight=-8.000000
     EyeHeight=-8.000000
     Health=700
     Mesh=SkeletalMesh'Cannons.CielingCannon'
     PrePivot=(Z=24.000000)
     Skins(0)=Shader'EXTREMES.Cannons.CeilingCannonShader'
     CollisionRadius=40.000000
     CollisionHeight=24.000000
     Mass=100.000000
}
