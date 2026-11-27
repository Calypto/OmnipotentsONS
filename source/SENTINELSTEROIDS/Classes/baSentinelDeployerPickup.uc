//=============================================================================
// baSentinelDeployerPickup
// http://come.to/MrEvil
//=============================================================================
class baSentinelDeployerPickup extends WeaponPickup;

function SetWeaponStay()
{
	bWeaponStay = false;
}

function float GetRespawnTime()
{
	return ReSpawnTime;
}

//Very desireable item for defenders.
//Note: This never seems to get called?
function float DetourWeight(Pawn Other, float PathWeight)
{
	if(!AIController(Other.Controller).PriorityObjective() && Bot(Other.Controller).Squad.GetOrders() == 'Defend')
		return MaxDesireability;

	return 0;
}

function float BotDesireability(Pawn Bot)
{
	local Weapon AlreadyHas;
	local float Desire;

	if(Bot.Controller.bHuntPlayer || AIController(Bot.Controller).PriorityObjective())
		return 0;

	Desire = MaxDesireability;

	AlreadyHas = Weapon(Bot.FindInventoryType(InventoryType));

	//Can't pick up if already at maximum ammo capacity.
	if(AlreadyHas != None)
	{
		if(bHidden || AlreadyHas.AmmoMaxed(0))
			return 0;
	}

	if(Bot(Bot.Controller).Squad.GetOrders() == 'Defend')
		Desire *= 4;
	else
		Desire *= 0.5;

	return Desire;
}

defaultproperties
{
     bWeaponStay=False
     MaxDesireability=2.000000
     InventoryType=Class'SENTINELSTEROIDS.baSentinelDeployer'
     RespawnTime=120.000000
     PickupMessage="You got the Sentinel Deployer."
     PickupSound=Sound'PickupSounds.ShieldGunPickup'
     PickupForce="ShieldGunPickup"
     MessageClass=Class'UnrealGame.PickupMessagePlus'
     Mesh=SkeletalMesh'Cannons.FloorCannon'
     DrawScale=0.800000
     PrePivot=(Z=-32.000000)
     Skins(0)=Shader'EXTREMES.Pickup.PickupShader'
}
