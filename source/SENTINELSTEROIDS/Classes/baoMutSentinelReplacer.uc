//=============================================================================
// MutSentinelReplacer - Gives Sentinel Deployer and replaces things with ammo.
// note the monster gun is not broken anymore
//=============================================================================
class baomutSEntinelReplacer extends Mutator
	Config(SENTINELSTEROIDS);

var config int DMMaxCannons, TeamMaxCannons, InvasionMaxCannons;
var config bool bReplaceShield, bReplaceSuperShield, bReplaceSuperHealth;
var config int HealthPercentReplaced, AdrenalinePercentReplaced;
var config bool bAllowUpgrades, bGOUL, bBUZZG, bMonsterG;

function ModifyPlayer(Pawn Other)
{
	Other.GiveWeapon("SENTINELSTEROIDS.baSentinelDeployer");
        
        if(bGOUL)
	Other.GiveWeapon("SENTINELSTEROIDS.baOMEGA");

        if(bmonsterG)
        Other.GiveWeapon("SENTINELSTEROIDS.baMonsterGUN");

        if(bBUZZG)
        Other.GiveWeapon("SENTINELSTEROIDS.baBUZZSAW");
        
        Super.ModifyPlayer(Other);
}

function bool AlwaysKeep(Actor Other)
{
	if(Other.IsA('xPickUpBase'))
	{
		if(bReplaceShield && xPickUpBase(Other).PowerUp == class'ShieldPack')
		{
			if(FRand() < 0.5)
				xPickUpBase(Other).PowerUp = class'SENTINELSTEROIDS.baSentinelDeployerAmmoePickup';
			else
				xPickUpBase(Other).PowerUp = class'SENTINELSTEROIDS.baSentinelDeployerAlternativeAmmoPickup';

			return true;
		}

		if(bReplaceSuperShield && xPickUpBase(Other).PowerUp == class'SuperShieldPack')
		{
			if(FRand() < 0.5)
				xPickUpBase(Other).PowerUp = class'SENTINELSTEROIDS.baSentinelDeployerAmmoePickup';
			else
				xPickUpBase(Other).PowerUp = class'SENTINELSTEROIDS.baSentinelDeployerAlternativeAmmoPickup';

			return true;
		}

		if(bReplaceSuperHealth && xPickUpBase(Other).PowerUp == class'SuperHealthPack')
		{
			if(FRand() < 0.5)
				xPickUpBase(Other).PowerUp = class'SENTINELSTEROIDS.baSentinelDeployerAmmoePickup';
			else
				xPickUpBase(Other).PowerUp = class'SENTINELSTEROIDS.baSentinelDeployerAlternativeAmmoPickup';

			return true;
		}
	}
	else if(Other.IsA('baSentinelDeployer'))
		return true;
	
        else if(bGoul && Other.IsA('baOMEGA'))
			return true;

        else if(bmonsterG && Other.IsA('baMonsterGUN'))
			return true;

        else if(bBUZZG && Other.IsA('baBUZZSAW'))
			return true;

	return false;
}

function bool CheckReplacement(Actor Other, out byte bSuperRelevant)
{
	bSuperRelevant = 0;

	if(Other.IsA('MiniHealthPack') && HealthPercentReplaced > 0 && Rand(100) < HealthPercentReplaced)
	{
		ReplaceWith(Other, "SENTINELSTEROIDS.baGuardSmallAmmoPickup");
		return false;
	}
	else if(Other.IsA('AdrenalinePickup') && AdrenalinePercentReplaced > 0 && Rand(100) < AdrenalinePercentReplaced)
	{
		ReplaceWith(Other, "SENTINELSTEROIDS.baSentinelDeployerSmallAmmoPickup");
		return false;
	}

	return true;
}

//Make current settings visible in the server browser.
function GetServerDetails(out GameInfo.ServerResponseLine ServerState)
{
	local int i;

	Super.GetServerDetails(ServerState);

	i = ServerState.ServerInfo.Length;

	if(bReplaceShield)
	{
		ServerState.ServerInfo.Length = i+1;
		ServerState.ServerInfo[i].Value = "Replaced:"@"Shield";
		i++;
	}

	if(bGOUL)
	{
		ServerState.ServerInfo.Length = i+1;
		ServerState.ServerInfo[i].Value = "BonusWeapon:"@"GoulGun#5";
		i++;
	}

        if(bMonsterG)
	{
		ServerState.ServerInfo.Length = i+1;
		ServerState.ServerInfo[i].Value = "BonusWeapon:"@"MonsterSpawner#0";
		i++;
	}

        if(bBUZZG)
	{
		ServerState.ServerInfo.Length = i+1;
		ServerState.ServerInfo[i].Value = "BonusWeapon:"@"AntiGrav-Plasma Cutter#1";
		i++;
	}

	if(bReplaceSuperShield)
	{
		ServerState.ServerInfo.Length = i+1;
		ServerState.ServerInfo[i].Value = "Replaced:"@"Super-Shield";
		i++;
	}

	if(bReplaceSuperHealth)
	{
		ServerState.ServerInfo.Length = i+1;
		ServerState.ServerInfo[i].Value = "Replaced:"@"Super-Health";
		i++;
	}

	ServerState.ServerInfo.Length = i+1;
	ServerState.ServerInfo[i].Value = HealthPercentReplaced$"% of health vials replaced";
	i++;

	ServerState.ServerInfo.Length = i+1;
	ServerState.ServerInfo[i].Value = AdrenalinePercentReplaced$"% of adrenaline pills replaced";
	i++;

	ServerState.ServerInfo.Length = i+1;

	if(string(Level.GetGameClass()) ~= "SkaarjPack.Invasion")
		ServerState.ServerInfo[i].Value = "Max"@Default.InvasionMaxCannons@"Sentinels per player";
	else if(Level.Game.IsA('TeamGame'))
		ServerState.ServerInfo[i].Value = "Max"@Default.TeamMaxCannons@"Sentinels per player";
	else
		ServerState.ServerInfo[i].Value = "Max"@Default.DMMaxCannons@"Sentinels per player";

	i++;

	ServerState.ServerInfo.Length = i+1;

	if(bAllowUpgrades)
		ServerState.ServerInfo[i].Value = "Upgrades enabled";
	else
		ServerState.ServerInfo[i].Value = "Upgrades disabled";
}

defaultproperties
{
     DMMaxCannons=3
     TeamMaxCannons=10
     InvasionMaxCannons=26
     bReplaceShield=True
     bReplaceSuperShield=True
     bReplaceSuperHealth=True
     HealthPercentReplaced=90
     AdrenalinePercentReplaced=90
     bAllowUpgrades=True
     bGOUL=True
     bBUZZG=True
     bMonsterG=True
     ConfigMenuClassName="SENTINELSTEROIDS.baSentinelReplacerConfig"
     FriendlyName="Vaptor's SuperCharged: Sentinel Advanced"
     Description="Gives A MORE POWERFULL Sentinel Deployer as a default weapon And (3 optional Bonus Hand Weapons) and replaces some power-ups with Sentinel Deployer ammo and replaces minihealth with monster maker ammo."
     bAlwaysRelevant=True
}
