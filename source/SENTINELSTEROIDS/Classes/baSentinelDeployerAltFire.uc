//=============================================================================
// baSentinelDeployerAltFire
// http://come.to/MrEvil
//=============================================================================
class baSentinelDeployerAltFire extends WeaponFire;

var float RepairRange;
var int HealthPerAmmo, DamagePerSabotage;
var sound RepairSounds[7];

function DoFireEffect()
{
	local baSentinel SentinelToRepair;

	//No repairing in DM.
	if(!Level.Game.bTeamGame)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 0);
		return;
	}

	SentinelToRepair = baSentinelDeployer(Weapon).SentinelInRange(RepairRange, False, True);

	if(SentinelToRepair == None)
	{
		Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 6);
		return;
	}

	if(SentinelToRepair.InstigatorController.SameTeamAs(Instigator.Controller))
	{
		//No repairing without ammo.
		if(Weapon.AmmoAmount(ThisModeNum) < 1)
		{
			Instigator.ReceiveLocalizedMessage(class'baDeployerMessage', 7);
			return;
		}

		DoRepairs(SentinelToRepair);
	}
	else
		Sabotage(SentinelToRepair);
}

function DoRepairs(baSentinel SentinelToRepair)
{
	if(SentinelToRepair.Health >= SentinelToRepair.Default.Health)
		return;

	SentinelToRepair.Health = FMin(SentinelToRepair.Health + HealthPerAmmo, SentinelToRepair.Default.Health);
	Weapon.PlaySound(RepairSounds[Rand(7)], SLOT_Interact, TransientSoundVolume,,,, false);
	Weapon.ConsumeAmmo(ThisModeNum, 1);
}

function Sabotage(baSentinel SentinelToSabotage)
{
	Local baSentinelUpgrade U;
	local array<baSentinelUpgrade> UA;
	local int i;

	SentinelToSabotage.TakeDamage(DamagePerSabotage, None, SentinelToSabotage.Location, vect(0, 0, 0), None);
	Weapon.PlaySound(RepairSounds[Rand(7)], SLOT_Interact, TransientSoundVolume,,,, false);

	//Small chance of destroying a random upgrade, but not weapons.
	if(SentinelToSabotage.Upgrade != None && FRand() < 0.2)
	{
		U = SentinelToSabotage.Upgrade;

		while(true)
		{
			UA[i] = U;
			U = U.NextUpgrade;

			if(U == None)
				break;

			i++;
		}

		i = Rand(UA.Length);

		U = UA[i];

		if(!U.IsA('baSentinelWeapon'))
			U.RemoveUpgrade();
	}
}

//So bots can do repairs (yes, they cheat just a little bit).
function DoStuff()
{
	local Controller C;

	if(Weapon == None || Weapon.AmmoAmount(0) <= 0)
		return;

	for(C = Level.ControllerList; C != None; C = C.NextController)
	{
		if(C.Pawn == None || C.Pawn.Health >= C.Pawn.Default.Health || !C.Pawn.IsA('baSentinel'))
			continue;

		if(baSentinel(C.Pawn).InstigatorController != Instigator.Controller && !C.SameTeamAs(Instigator.Controller))
			continue;

		if(VSize(C.Pawn.Location - Instigator.Location) > RepairRange * 1.5)
			continue;

		DoRepairs(baSentinel(C.Pawn));
	}
}

defaultproperties
{
     RepairRange=200.000000
     HealthPerAmmo=15
     DamagePerSabotage=30
     RepairSounds(0)=Sound'IndoorAmbience.clank1'
     RepairSounds(1)=Sound'IndoorAmbience.clank2'
     RepairSounds(2)=Sound'IndoorAmbience.clank4'
     RepairSounds(3)=Sound'WeaponSounds.BaseGunTech.BReload4'
     RepairSounds(4)=Sound'WeaponSounds.BaseGunTech.BReload5'
     RepairSounds(5)=Sound'WeaponSounds.BaseGunTech.BReload9'
     RepairSounds(6)=Sound'WeaponSounds.BaseGunTech.BReload10'
     FireEndAnim=
     FireRate=0.300000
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
