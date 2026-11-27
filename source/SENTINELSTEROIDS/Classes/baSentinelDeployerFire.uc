//=============================================================================
// baSentinelDeployerFire
// http://come.to/MrEvil
//=============================================================================
class baSentinelDeployerFire extends WeaponFire;

var class<baSentinel> FloorSentinelClass, CeilingSentinelClass;
var() sound DeploySound, FailSound;
var() float MaxSpawnHeight, UpgradeRange;
var() float EnemyCoreRadius;

var int i;

function DoFireEffect()
{
	if(Instigator.Controller.IsA('PlayerController') && baSentinelDeployer(Weapon).SentinelInRange(UpgradeRange, True) != None)
	{
		Instigator.Controller.bFire = 0;
		Instigator.Controller.bAltFire = 0;
		PlayerController(Instigator.Controller).ClientOpenMenu("SENTINELSTEROIDS.baupgrademenu");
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
		if(!DeployCeiling(X))
			return false;
	}
	else
	{
		if(!DeployFloor(X))
			return false;
	}

	return true;
}

function bool DeployFloor(vector X)
{
	local Vector DeployLocation;
	local baSentinel PlacedSentinel;

	if(!CanDeploy())
		return false;

	DeployLocation = Instigator.Location + X * 100;

	if(EnemyCoreNearby(DeployLocation))
	{
		DenyDeploy("Cannot deploy near the enemy power core!");
		return false;
	}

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
		Weapon.ConsumeAmmo(ThisModeNum, FloorSentinelClass.Default.AmmoCost);

		if(baSentinelDeployer(Weapon).BodgedBot != None)
			while(RandomUpgrade(PlacedSentinel))
				continue;

		return true;
	}

	return false;
}

//Bots use this to 'cheat' and create whatever upgrades they can afford instantly.
//TODO: Make bots apply upgrades intelligently.
function bool RandomUpgrade(baSentinel SentinelToRandomize)
{
	local array< class<baSentinelUpgrade> > UpgradeArray;
	local int RandomNumber;

	baSentinelDeployer(Weapon).GetAllowedUpgrades(UpgradeArray, SentinelToRandomize);

	if(UpgradeArray.Length > 0)
	{
		RandomNumber = Rand(UpgradeArray.Length);

		if(Weapon.AmmoAmount(0) >= UpgradeArray[RandomNumber].Default.AmmoCost && SentinelToRandomize.CreateUpgrade(UpgradeArray[RandomNumber]))
		{
			Weapon.ConsumeAmmo(ThisModeNum, UpgradeArray[RandomNumber].Default.AmmoCost);
			return true;
		}
	}

	return false;
}

function bool DeployCeiling(vector X)
{
	local Vector DeployLocation, HitLocation, HitNormal;
	local Actor Other;
	local baSentinel PlacedSentinel;

	if(Instigator.IsHumanControlled())
		Other = Weapon.Trace(HitLocation, HitNormal, Instigator.Location + (X * MaxSpawnHeight), Instigator.Location + (X * 64), true, vect(16, 16, 16));
	else
		Other = Weapon.Trace(HitLocation, HitNormal, Instigator.Location + vect(0, 0, 400), Instigator.Location + vect(0, 0, 64), true, vect(16, 16, 16));

	if(Other == None)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 4);
		return false;
	}

	if(EnemyCoreNearby(HitLocation))
	{
		DenyDeploy("Cannot deploy near the enemy power core!");
		return false;
	}

	if(!CanDeploy())
		return false;

	if(!Other.bWorldGeometry)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 3);
		return false;
	}

	if(!Weapon.FastTrace(HitLocation - vect(0, 0, 150), HitLocation))
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 3);
		return false;
	}

	if(Acos(HitNormal dot vect(0, 0, -1)) > 3.14159265359 / 4)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 5);
		return false;
	}

	DeployLocation = HitLocation - vect(0, 0, 10);
	PlacedSentinel = Spawn(CeilingSentinelClass,,, DeployLocation, rot(0, 0, 0));

	if(PlacedSentinel != None)
	{
		PlacedSentinel.SetBase(Other);
		PlacedSentinel.InitializeFor(Instigator);
		Weapon.PlaySound(DeploySound, SLOT_Interact, TransientSoundVolume,,,, false);
		Weapon.ConsumeAmmo(ThisModeNum, CeilingSentinelClass.Default.AmmoCost);
		return true;
	}

	return false;
}

//Horizontal distance check against the enemy team's final Power Core only.
//FinalCore[] never indexes Power Nodes, so deploying near nodes stays allowed.
function bool EnemyCoreNearby(vector TestLocation)
{
	local ONSOnslaughtGame G;
	local int Team;

	G = ONSOnslaughtGame(Level.Game);
	if(G == None || G.PowerCores.Length == 0)
		return false;

	Team = Instigator.GetTeamNum();
	if(Team > 1)
		return false;

	return VSize((G.PowerCores[G.FinalCore[1 - Team]].Location - TestLocation) * vect(1,1,0)) < EnemyCoreRadius;
}

function DenyDeploy(string Reason)
{
	local PlayerController PC;

	PC = PlayerController(Instigator.Controller);
	if(PC != None)
	{
		PC.ClientPlaySound(Sound'MenuSounds.denied1');
		PC.ClientMessage(Reason);
	}
}

function bool CanDeploy()
{
	local Controller C;
	local int CannonCount;

	if(Instigator == None)
		return false;

	for(C = Level.ControllerList; C != None; C = C.nextController)
	{
		if(C.IsA('baSentinelController') && baSentinelController(C).Cannon.InstigatorController == Instigator.Controller)
			CannonCount++;
	}

	if(CannonCount >= baSentinelDeployer(Weapon).MaxCannons)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 1);
		return false;
	}

	if(Weapon.AmmoAmount(ThisModeNum) < FloorSentinelClass.Default.AmmoCost)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 2);
		return false;
	}

	return true;
}

//A sort of Timer substitute, called every second from the weapon, as neither Timer nor ModeTick are called unless the weapon is active.
function DoStuff(){}

//Dynamic arrays can't be replicated, so replicate each value individually in a function. It's rather slow doing it like this.
auto state LoadingUpgrades
{
	function DoStuff()
	{
		if(!Instigator.IsLocallyControlled())
		{
			for(i = 0; i < baSentinelDeployer(Weapon).UpgradeClasses.Length; i++)
				baSentinelDeployer(Weapon).AddToUpgradeList(i, baSentinelDeployer(Weapon).UpgradeClasses[i]);
		}

		if(Weapon.Role == ROLE_Authority && !Instigator.IsHumanControlled())
			GotoState('BotState');
		else
			GotoState('');
	}
}

state BotState
{
	//So bots can do upgrades (yes, they cheat just a little bit).
	function DoStuff()
	{
		local Controller C;

		if(Weapon == None || Weapon.AmmoAmount(0) <= 0)
			return;

		for(C = Level.ControllerList; C != None; C = C.NextController)
		{
			if(C.Pawn == None || C.Pawn.Health >= C.Pawn.Default.Health || !C.Pawn.IsA('baSentinel'))
				continue;

			if(baSentinel(C.Pawn).InstigatorController != Instigator.Controller)
				continue;

			if(VSize(C.Pawn.Location - Instigator.Location) > UpgradeRange)
				continue;

			RandomUpgrade(baSentinel(C.Pawn));
		}
	}
}

defaultproperties
{
     FloorSentinelClass=Class'SENTINELSTEROIDS.baFloorSentinel'
     CeilingSentinelClass=Class'SENTINELSTEROIDS.baCeilingSentinel'
     DeploySound=Sound'WeaponSounds.BaseGunTech.BReload2'
     MaxSpawnHeight=300.000000
     UpgradeRange=300.000000
     EnemyCoreRadius=4096.000000
     bWaitForRelease=True
     FireEndAnim=
     FireRate=1.000000
     AmmoClass=Class'SENTINELSTEROIDS.baSentinelDeployerAmmo'
     ShakeRotMag=(Z=60.000000)
     ShakeRotRate=(Z=4000.000000)
     ShakeRotTime=6.000000
     ShakeOffsetMag=(Y=1.000000,Z=1.000000)
     ShakeOffsetRate=(X=1000.000000,Y=1000.000000,Z=1000.000000)
     ShakeOffsetTime=3.000000
     BotRefireRate=0.000000
     aimerror=0.000000
}
