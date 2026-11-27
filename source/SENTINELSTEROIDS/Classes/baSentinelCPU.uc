//=============================================================================
// SentinelCPU - Improves prediction for firing.
// http://come.to/MrEvil
//=============================================================================
class baSentinelCPU extends baSentinelUpgrade;

function InitFor(baSentinel S)
{
	Super.InitFor(S);

	S.AimAhead = 1.0;
	S.MaxAimError *= 0.5;
}

function RemoveUpgrade(optional bool bRemoveAll)
{
	if(baSentinel != None)
	{
		baSentinel.AimAhead = baSentinel.Default.AimAhead;
		baSentinel.MaxAimError = baSentinel.Default.MaxAimError;
	}

	Super.RemoveUpgrade(bRemoveAll);
}

defaultproperties
{
     AmmoCost=10
     UpgradeName="CPU"
     Description="High-speed replacement CPU for improved target prediction.||Custom multimedia instruction set allows you to play the latest games at silky-smooth frame-rates on the built-in screen."
     ActivateSound=Sound'GameSounds.DDAverted'
     TransientSoundVolume=0.150000
}
