//=============================================================================
// FloorSentinel - Latches on to the floor and shoots at things.
// http://come.to/MrEvil
//=============================================================================
class baFloorSentinel extends baSentinel
	placeable;

simulated function bool AllowUpgrade(class<baSentinelUpgrade> NewUpgradeClass)
{
	if(!NewUpgradeClass.Default.bFitsFloor)
		return false;

	return Super.AllowUpgrade(NewUpgradeClass);
}

defaultproperties
{
     YawSpeed=20000.000000
     PitchSpeed=20000.000000
     AimAhead=0.800000
     HearingAdjustment=-0.500000
     TeamMarkerOffset=(Z=32.000000)
     DefaultWeaponClass=Class'SENTINELSTEROIDS.baSentinelPulse'
     CentreOffset=(Z=-4.000000)
     HearingThreshold=3000.000000
     SightRadius=7000.000000
     BaseEyeHeight=16.000000
     EyeHeight=16.000000
     Physics=PHYS_Falling
     PrePivot=(Z=-32.000000)
     Skins(0)=Shader'EXTREMES.Cannons.FloorCannonShader'
}
