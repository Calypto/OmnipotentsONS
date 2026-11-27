//=============================================================================
// baSentinelMotors - Increases rotation speed.
// http://come.to/MrEvil
//=============================================================================
class baSentinelMotors extends baSentinelUpgrade;

function InitFor(baSentinel S)
{
	Super.InitFor(S);

	S.YawSpeed *= 1.6;
	S.PitchSpeed *= 1.6;
}

function RemoveUpgrade(optional bool bRemoveAll)
{
	if(baSentinel != None)
	{
		baSentinel.YawSpeed = baSentinel.Default.YawSpeed;
		baSentinel.PitchSpeed = baSentinel.Default.PitchSpeed;
	}

	Super.RemoveUpgrade(bRemoveAll);
}

defaultproperties
{
     AmmoCost=30
     UpgradeName="Organic Motors"
     Description="Top-of-the-line organic motors, far more efficient than the standard electric motors. Fitted with these, a Sentinel will be able to aim faster and more accurately than before.||It is recommeded that the motors are fed with a high-quality dog food once a week. The estimated lifespan is 20 years, although some degredation in performace can be expected past 15 years."
     ActivateSound=Sound'ONSVehicleSounds-S.PowerNode.PwrNodeStartBuild03'
}
