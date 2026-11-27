//=============================================================================
// SentinelSensors - Improves detection of enemies.
// http://come.to/MrEvil
//=============================================================================
class baSentinelSensors extends baSentinelUpgrade;

function InitFor(baSentinel S)
{
	Super.InitFor(S);

	S.SightRadius *= 1.2;
	S.SensorAngle += (360 - S.SensorAngle) * 0.5;
	S.Controller.FovAngle = S.SensorAngle;
	S.PeripheralVision -= 0.5;
	S.PeripheralVision = FMax(S.PeripheralVision, -1.0);
	S.HearingAdjustment *= 0.5;
	S.HearingThreshold *= 1.2;
}

function RemoveUpgrade(optional bool bRemoveAll)
{
	if(baSentinel != None && baSentinel.Controller != None)
	{
		baSentinel.SightRadius = baSentinel.Default.SightRadius;
		baSentinel.SensorAngle = baSentinel.Default.SensorAngle;
		baSentinel.Controller.FovAngle = baSentinel.SensorAngle;
		baSentinel.PeripheralVision = baSentinel.Default.PeripheralVision;
		baSentinel.HearingAdjustment = baSentinel.Default.HearingAdjustment;
		baSentinel.HearingThreshold = baSentinel.Default.HearingThreshold;
	}

	Super.RemoveUpgrade(bRemoveAll);
}

defaultproperties
{
     AmmoCost=40
     UpgradeName="Sensors"
     Description="A set of high sensitivity audio and visual sensors. Allows more accurate target detection over a wider angle and greater range than the standard sensors."
     ActivateSound=Sound'WeaponSounds.TAGRifle.TAGFireB'
}
