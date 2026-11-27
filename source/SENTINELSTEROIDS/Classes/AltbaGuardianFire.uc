//=============================================================================
// baSentinelDeployerFire
// http://come.to/MrEvil
//=============================================================================
class AltbaGuardianFire extends WeaponFire;

var class<PROTECTORBOT> FloorSentinelClass;
var abaFriendlyMonsterController abaFriendlyMonsterController;
var() sound DeploySound, FailSound;
var() float MaxSpawnHeight, UpgradeRange;
var     int     TeamNum;

var int i;

function DoFireEffect()
{
	if(Instigator.Controller.IsA('PlayerController') && baMonsterGUN(Weapon).SentinelInRange(UpgradeRange, True) != None)
	{
		Instigator.Controller.bFire = 0;
		Instigator.Controller.bAltFire = 0;
		//PlayerController(Instigator.Controller).ClientOpenMenu("SENTINELSTEROIDS.baupgrademenu");
		return;
	}

	Deploy(false);
}

function bool Deploy(bool bForceCeiling)
{
	local Vector X, Y, Z;

	Weapon.GetViewAxes(X, Y, Z);

	if(rotator(X).Pitch > 1124 || bForceCeiling)
	{
		if(!DeployFloor(X))
			return false;
	}
	return true;
}

function bool DeployFloor(vector X)
{
	local Vector DeployLocation;
	local PROTECTORBOT PlacedSentinel;


	if(!CanDeploy())
		return false;

	DeployLocation = Instigator.Location + X * 100;

	if(!Weapon.FastTrace(DeployLocation, Instigator.Location))
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 3);
		return false;
	}

	PlacedSentinel = Spawn(FloorSentinelClass,,, DeployLocation, rot(0, 0, 0));

	if(PlacedSentinel != None)
	{
		PlacedSentinel.InitializeFor(Instigator);

		//Just in case Sentinel destroyed itself on initialization...
		if(PlacedSentinel == None)
			return false;

		Weapon.PlaySound(DeploySound, SLOT_Interact, TransientSoundVolume,,,, false);
		Weapon.ConsumeAmmo(ThisModeNum, 60);

		return true;
	}

	return false;
}

function bool CanDeploy()
{
	if(Instigator == None)
		return false;

	if(Weapon.AmmoAmount(ThisModeNum) < 60)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 2);
		return false;
	}

	return true;
}

//A sort of Timer substitute, called every second from the weapon, as neither Timer nor ModeTick are called unless the weapon is active.
function DoStuff(){}

defaultproperties
{
     FloorSentinelClass=Class'SENTINELSTEROIDS.PROTECTORBOT'
     DeploySound=Sound'WeaponSounds.BaseGunTech.BReload2'
     MaxSpawnHeight=300.000000
     bWaitForRelease=True
     FireEndAnim=
     FireRate=1.000000
     AmmoClass=Class'SENTINELSTEROIDS.baGuardDeployerAmmo'
     ShakeRotMag=(Z=60.000000)
     ShakeRotRate=(Z=4000.000000)
     ShakeRotTime=6.000000
     ShakeOffsetMag=(Y=1.000000,Z=1.000000)
     ShakeOffsetRate=(X=1000.000000,Y=1000.000000,Z=1000.000000)
     ShakeOffsetTime=3.000000
     BotRefireRate=0.000000
     aimerror=0.000000
}
