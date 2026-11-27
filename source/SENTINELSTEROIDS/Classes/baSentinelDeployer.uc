//=============================================================================
// baSentinelDeployer - Deploys Sentinels.
// http://come.to/MrEvil
//=============================================================================
class baSentinelDeployer extends EXWoEWeapon;

#exec OBJ LOAD FILE=../Textures/EXTREMES.utx

var bot BodgedBot;
var int NextCheckTime, UpgradeCheckTime;
var float RepairCheckTime;
var int MaxCannons;
var bool bAllowUpgrades;

var vector MarkerLocations[5];

//Used by upgrade menu.
var array< class<baSentinelUpgrade> > UpgradeClasses;
var array<string> Descriptions;

replication
{
	reliable if(Role == ROLE_Authority)
		MaxCannons, bAllowUpgrades;

	reliable if(Role == ROLE_Authority)
		AddToUpgradeList;

	unreliable if(Role == ROLE_Authority)
		MarkerLocations;

	reliable if(Role < ROLE_Authority)
		DoUpgrade, DoRemove;
}

simulated function PreBeginPlay()
{
	Super.PreBeginPlay();

	if(Role < ROLE_Authority || Level.Game == None)
		return;

	bAllowUpgrades = class'SENTINELSTEROIDS.baomutSEntinelReplacer'.Default.bAllowUpgrades;

	if(Level.Game.IsA('TDM'))
	{
		bAllowUpgrades = true;

		if(Level.Game.IsA('LastStand'))
			MaxCannons = 3;
		else
			MaxCannons = 1;
	}
	else if(Level.Game.IsA('Invasion'))
		MaxCannons = class'SENTINELSTEROIDS.baomutSEntinelReplacer'.Default.InvasionMaxCannons;
	else if(Level.Game.bTeamGame)
		MaxCannons = class'SENTINELSTEROIDS.baomutSEntinelReplacer'.Default.TeamMaxCannons;
	else
		MaxCannons = class'SENTINELSTEROIDS.baomutSEntinelReplacer'.Default.DMMaxCannons;

	NextCheckTime = Level.TimeSeconds + 1;
	UpgradeCheckTime = NextCheckTime;
	RepairCheckTime = NextCheckTime;
}

simulated function PostBeginPlay()
{
	Super.PostBeginPlay();

	if(Role == ROLE_Authority)
		LoadUpgrades();
}

//Returns a sentinel belonging to the player, or a sentinel belonging to the same team if !bOnlyOwn, or any Sentinel if bAny.
simulated function baSentinel SentinelInRange(float Range, bool bOnlyOwn, optional bool bAny)
{
	local Vector HitLocation, HitNormal;
	local Actor A;
	local Vector X, Y, Z;

	GetViewAxes(X, Y, Z);

	foreach TraceActors(class'Actor', A, HitLocation, HitNormal, Instigator.Location + X * Range, Instigator.Location)
	{
		if(A == None)
			continue;

		if(A.bWorldGeometry)
			return None;

		if(A.IsA('baSentinel'))
		{
			if(baSentinel(A).InstigatorController == Instigator.Controller)
				return baSentinel(A);

			if(!bOnlyOwn && baSentinel(A).InstigatorController.SameTeamAs(Instigator.Controller))
				return baSentinel(A);

			if(bAny)
				return baSentinel(A);
		}
	}

	return None;
}

simulated function DoRemove(baSentinel SentinelToRemove)
{
	if(SentinelToRemove == None)
		return;

	AddAmmo(SentinelToRemove.AmmoValue(), 0);
	SentinelToRemove.Died(None, None, SentinelToRemove.Location);
}

simulated function DoUpgrade(class<baSentinelUpgrade> NewUpgrade)
{
	local baSentinel SentinelToUpgrade;

	if(!bAllowUpgrades)
	{
		warn("Tried to add an upgrade but they are disabled.");
		return;
	}

	if(NewUpgrade == None)
	{
		warn("Tried to add an upgrade that doesn't exist.");
		return;
	}

	SentinelToUpgrade = SentinelInRange(class'SENTINELSTEROIDS.baSentinelDeployerFire'.Default.UpgradeRange, true);

	if(SentinelToUpgrade == None)
	{
		Instigator.ReceiveLocalizedMessage(class'SENTINELSTEROIDS.baDeployerMessage', 9);
		return;
	}

	if(AmmoAmount(0) < NewUpgrade.Default.AmmoCost)
	{
		Instigator.ReceiveLocalizedMessage(class'SENTINELSTEROIDS.baDeployerMessage', 8);
		return;
	}

	if(SentinelToUpgrade.CreateUpgrade(NewUpgrade))
		ConsumeAmmo(0, NewUpgrade.Default.AmmoCost);
	else
		warn("Sentinel failed to accept upgrade");
}

function GiveTo(Pawn Other, optional Pickup Pickup)
{
	Super.GiveTo(Other, Pickup);

	if(Role == ROLE_Authority && Instigator != None && Instigator.Controller.IsA('Bot'))
	{
		NextCheckTime = Level.TimeSeconds + 5; //Never deploy right away.
		BodgedBot = Bot(Instigator.Controller);
	}
}

simulated function bool HasAmmo()
{
	return true;
}

//Make bots really want this.
simulated function float DesireAmmo(class<Inventory> NewAmmoClass, bool bDetour)
{
	local int i;
	local float curr, max;

	for ( i=0; i<2; i++ )
		if ( NewAmmoClass == AmmoClass[i] )
		{
			if ( AmmoMaxed(i) )
				return -100;

			curr = AmmoAmount(i);
			max = MaxAmmo(i);

			return (1 - curr / max) * 100;
		}

	return 0;
}

//Bots should never try to wield the weapon.
function float GetAIRating()
{
	return 0;
}

//Change ammo icon do indicate which type of Sentinel may be spawned.
simulated event WeaponTick(float dt)
{
	local int ViewPitch;
	local class<Ammunition> A;

	ViewPitch = Instigator.GetViewRotation().Pitch;

	A = GetAmmoClass(0);

	if(A != None)
	{
		if(ViewPitch > 1124 && ViewPitch < 31744)
		{
			A.Default.IconCoords.X1 = 280;
			A.Default.IconCoords.X2 = 355;
		}
                else
                if(ViewPitch > 3024 && ViewPitch > 3124)
                {
			A.Default.IconCoords.X1 = 460;
			A.Default.IconCoords.X2 = 500;
		}
                else
		{
			A.Default.IconCoords.X1 = 155;
			A.Default.IconCoords.X2 = 256;
		}
	}

	if(Role == ROLE_authority && PlayerController(Instigator.Controller) != None)
		SortMarkers();
}

//I would do this in SentinelTelemeter.uc, but that causes replication problems that I can't solve.
function SortMarkers()
{
	local Controller C;
	local vector NextMarkerLoc;
	local float NextMarkerDist;
	local int i;
	local array<vector> ClosestMarkers;

	ClosestMarkers.Length = ArrayCount(MarkerLocations);

	for(C = Level.ControllerList; C != None; C = C.NextController)
	{
		if(C.Enemy == None || !C.IsA('baSentinelController') || !C.SameTeamAs(Instigator.Controller))
			continue;

		if(!baSentinel(C.Pawn).HasUpgrade(Class'SENTINELSTEROIDS.baSentinelTelemeter'))
			continue;

		if(!baSentinelController(C).bEnemyIsVisible)
			continue;

		NextMarkerLoc = C.LastSeenPos;
		NextMarkerDist = VSize(NextMarkerLoc - Instigator.Location);

		for(i = 0; i < ArrayCount(MarkerLocations); i++)
		{
			if(ClosestMarkers[i] == vect(0, 0, 0) || NextMarkerDist < VSize(ClosestMarkers[i] - Instigator.Location))
			{
				ClosestMarkers.Insert(i, 1);
				ClosestMarkers[i] = NextMarkerLoc;
				ClosestMarkers.Length = ArrayCount(MarkerLocations);
				break;
			}
		}
	}

	for(i = 0; i < ArrayCount(MarkerLocations); i++)
		MarkerLocations[i] = ClosestMarkers[i];
}

//Force bots to deploy the baSentinel.
function Tick(float DeltaTime)
{
	local name BotState, BotOrders;

	if(Level.TimeSeconds >= UpgradeCheckTime)
	{
		UpgradeCheckTime = Level.TimeSeconds + 1;
		baSentinelDeployerFire(FireMode[0]).DoStuff();
	}

	if(BodgedBot == None || Level.Game.bGameEnded)
		return;

	if(Level.TimeSeconds >= RepairCheckTime)
	{
		RepairCheckTime = Level.TimeSeconds + 0.3; //Add FireRate of FireMode[1].
		baSentinelDeployerAltFire(FireMode[1]).DoStuff();
	}

	if(Level.TimeSeconds >= NextCheckTime && VSize(Instigator.Velocity) < 1)
	{
		NextCheckTime = Level.TimeSeconds + 1;

		//Don't deploy when trying to translocate or impact-jump.
		//Don't deploy when waiting for a lift.
		if(BodgedBot.bPreparingMove || LiftCenter(BodgedBot.MoveTarget) != None || LiftExit(BodgedBot.MoveTarget) != None)
			return;

		BotState = BodgedBot.GetStateName();
		BotOrders = BodgedBot.Squad.GetOrders();

		//Most likely to want to deploy when holding a defensible point.
		if(BotOrders == 'Defend')
		{
			if((BotState == 'Scripting' && FRand() < 0.9) || FRand() < 0.5)
			{
				NextCheckTime = Level.TimeSeconds + 10;

				if(FRand() < 0.8 && baSentinelDeployerFire(FireMode[0]).Deploy(true))
					return;

				baSentinelDeployerFire(FireMode[0]).Deploy(false);
			}
		}
		else
		{
			if(BotState == 'StakeOut' || FRand() < 0.8)
			{
				NextCheckTime = Level.TimeSeconds + 10;

				if(FRand() < 0.8 && baSentinelDeployerFire(FireMode[0]).Deploy(true))
					return;

				baSentinelDeployerFire(FireMode[0]).Deploy(false);
			}
		}
	}
}

simulated function DrawWeaponInfo(Canvas Canvas)
{
	NewDrawWeaponInfo(Canvas, 0);
}

//Draw markers on targets of Sentinels transmitting telemetry.
simulated function NewDrawWeaponInfo(Canvas Canvas, float YPos)
{
	local PlayerController PC;
	local int i;

	PC = PlayerController(Instigator.Controller);

	if(PC == None)
		return;

	HudBase(PC.myHUD).TargetMaterial = Texture'EXTREMES.TargetMarker';

	for(i = 0; i < ArrayCount(MarkerLocations); i++)
	{
		if(MarkerLocations[i] != vect(0, 0, 0))
		{
			PC.myHUD.SetTargeting(true, MarkerLocations[i], 0.2);
			PC.myHUD.DrawTargeting(Canvas);
		}
	}

	PC.myHUD.SetTargeting(false);
	HudBase(PC.myHUD).TargetMaterial = HudBase(PC.myHUD).Default.TargetMaterial;
}

//=============================================================================
// Utility functions:
//=============================================================================

//Upgrades are loaded from the int file(s) on the server, because int files are not pushed to clients.
simulated function LoadUpgrades()
{
	local string NextUpgrade, NextDesc;
	local int i;
	local class<baSentinelUpgrade> NextUpgradeClass;

	if(!bAllowUpgrades)
		return;

	//log("Loading upgrades.");

	GetNextIntDesc("SENTINELSTEROIDS.baSentinelUpgrade", 0, NextUpgrade, NextDesc);

	for(i = 1; NextUpgrade != ""; i++)
	{
		NextUpgradeClass = class<baSentinelUpgrade>(DynamicLoadObject(NextUpgrade, class'class'));

		if(NextUpgradeClass != None)
		{
			UpgradeClasses[UpgradeClasses.Length] = NextUpgradeClass;
			Descriptions[Descriptions.Length] = NextDesc;
		}

		GetNextIntDesc("SENTINELSTEROIDS.baSentinelUpgrade", i, NextUpgrade, NextDesc);
	}

	GetNextIntDesc("SENTINELSTEROIDS.baSentinelWeapon", 0, NextUpgrade, NextDesc);

	for(i = 1; NextUpgrade != ""; i++)
	{
		NextUpgradeClass = class<baSentinelUpgrade>(DynamicLoadObject(NextUpgrade, class'class'));

		if(NextUpgradeClass != None)
		{
			UpgradeClasses[UpgradeClasses.Length] = NextUpgradeClass;
			Descriptions[Descriptions.Length] = NextDesc;
		}

		GetNextIntDesc("SENTINELSTEROIDS.baSentinelWeapon", i, NextUpgrade, NextDesc);

	}
}

//Upgrades are replicated to clients here.
simulated function AddToUpgradeList(int i, class<baSentinelUpgrade> NextUpgradeClass)
{
	UpgradeClasses[i] = NextUpgradeClass;
	Descriptions[i] = NextUpgradeClass.Default.Description;

}

//For bots.
function GetAllowedUpgrades(out array< class<baSentinelUpgrade> > UpgradeArray, baSentinel SentinelToUpgrade)
{
	local int i, j;
	local int AmmoLimit;

	if(!bAllowUpgrades || AmmoAmount(0) <= 0 || UpgradeClasses.Length == 0)
		return;

	AmmoLimit = AmmoAmount(0);

	for(i = 0; i < UpgradeClasses.Length; i++)
	{
		//Don't let bots see upgrades they can't afford.
		if(UpgradeClasses[i].Default.AmmoCost > AmmoLimit)
			continue;

		//Bots shouldn't upgrade weapon more than once.
		if(UpgradeClasses[i].IsA('baSentinelWeapon') && SentinelToUpgrade.SWeapon != None && SentinelToUpgrade.SWeapon.Class != SentinelToUpgrade.DefaultWeaponClass)
			continue;

		if(!SentinelToUpgrade.AllowUpgrade(UpgradeClasses[i]))
			continue;

		UpgradeArray[j] = UpgradeClasses[i];
		j++;
	}
}

defaultproperties
{
     MaxCannons=1
     bAllowUpgrades=True
     UpgradeClasses(0)=Class'SENTINELSTEROIDS.baSentinelFlakCannon'
     UpgradeClasses(1)=Class'SENTINELSTEROIDS.baSentinelBioGun'
     UpgradeClasses(2)=Class'SENTINELSTEROIDS.baSentinelRocketLauncher'
     UpgradeClasses(3)=Class'SENTINELSTEROIDS.baSentinelSSR'
     UpgradeClasses(4)=Class'SENTINELSTEROIDS.baSentinelPulse'
     UpgradeClasses(5)=Class'SENTINELSTEROIDS.baSentinelMinigun'
     UpgradeClasses(6)=Class'SENTINELSTEROIDS.baSentinelFlamethrower'
     UpgradeClasses(7)=Class'SENTINELSTEROIDS.baSentinelSensors'
     UpgradeClasses(8)=Class'SENTINELSTEROIDS.baSentinelShield'
     UpgradeClasses(9)=Class'SENTINELSTEROIDS.baSentinelMotors'
     UpgradeClasses(10)=Class'SENTINELSTEROIDS.baSentinelTelemeter'
     UpgradeClasses(11)=Class'SENTINELSTEROIDS.baSentinelCloak'
     UpgradeClasses(12)=Class'SENTINELSTEROIDS.baSentinelCPU'
     UpgradeClasses(13)=Class'SENTINELSTEROIDS.baSentinelNetwork'
     UpgradeClasses(14)=Class'SENTINELSTEROIDS.baSentinelArmour'
     UpgradeClasses(15)=Class'SENTINELSTEROIDS.baSentinelShockCannon'
     UpgradeClasses(16)=Class'SENTINELSTEROIDS.baSentinelDisturberGun'
     UpgradeClasses(17)=Class'SENTINELSTEROIDS.baSentinelMiniguntwo'
     UpgradeClasses(18)=Class'SENTINELSTEROIDS.baSentinelLinkGun'
     UpgradeClasses(19)=Class'SENTINELSTEROIDS.baSentineliceGun'
     UpgradeClasses(20)=Class'SENTINELSTEROIDS.baSentinelWepMotors'
     UpgradeClasses(21)=Class'SENTINELSTEROIDS.baREGEN'
     UpgradeClasses(22)=Class'SENTINELSTEROIDS.baSentinelMinigunMED'
     UpgradeClasses(23)=Class'SENTINELSTEROIDS.baSentinelRockGun'
     UpgradeClasses(24)=Class'SENTINELSTEROIDS.baSentinelMinigunLG'
     Descriptions(0)="THE Flak Cannon (NEW)"
     Descriptions(1)="Best BIOGUN EVER DESIGNED"
     Descriptions(2)="woe"
     Descriptions(3)="The"
     Descriptions(4)="Standard"
     Descriptions(5)="Longrangeminigun"
     Descriptions(6)="Close"
     Descriptions(15)="SHOCK"
     Descriptions(16)="WARNING BFG SUPERWEPON"
     FireModeClass(0)=Class'SENTINELSTEROIDS.baSentinelDeployerFire'
     FireModeClass(1)=Class'SENTINELSTEROIDS.baSentinelDeployerAltFire'
     IdleAnim="Still"
     SelectAnim="Still"
     PutDownAnim="Still"
     SelectSound=Sound'WeaponSounds.Misc.shieldgun_change'
     SelectForce="ShieldGun_change"
     AIRating=1.500000
     CurrentRating=1.500000
     Description="Used to deploy, upgrade, retrieve, repair and sabotage Sentinels."
     EffectOffset=(X=70.000000,Y=10.000000)
     CustomCrosshair=5
     CustomCrossHairColor=(G=0,R=0)
     CustomCrossHairTextureName="ONSInterface-TX.grenadeLauncherReticle"
     InventoryGroup=0
     GroupOffset=158
     PickupClass=Class'SENTINELSTEROIDS.baSentinelDeployerPickup'
     PlayerViewOffset=(X=20.000000,Y=7.000000,Z=-13.000000)
     BobDamping=1.575000
     AttachmentClass=Class'SENTINELSTEROIDS.baSentinelDeployerAttachment'
     IconMaterial=Texture'EXTREMES.Misc.DeployerIcons'
     IconCoords=(X1=10,Y1=20,X2=121,Y2=95)
     ItemName="avdSentinel Deployer"
     Mesh=SkeletalMesh'Cannons.FloorCannon'
     DrawScale=0.300000
     Skins(0)=Shader'EXTREMES.Cannons.FloorCannonShader'
}
