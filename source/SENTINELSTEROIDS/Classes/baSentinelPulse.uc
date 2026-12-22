//=============================================================================
// SentinelPulse - Default weapon, fires link type projectiles.
// http://come.to/MrEvil
//=============================================================================
class baSentinelPulse extends baSentinelWeapon;

var() material MuzzleFlashSkinRed;
var() material MuzzleFlashSkinBlue;
var material MuzzleFlashSkin;

var() class<Projectile> RedProjectileClass;
var() class<Projectile> BlueProjectileClass;

simulated function SetTeam()
{
	//Clients can have this weapon without its Sentinel (not replicated yet, or already gone).
	if(baSentinel != None && !baSentinel.bIsInvasion)
	{
		if(TeamIndex == 0)
		{
			ProjectileClass = RedProjectileClass;
			MuzzleFlashSkin = MuzzleFlashSkinRed;
		}
		else
		{
			ProjectileClass = BlueProjectileClass;
			MuzzleFlashSkin = MuzzleFlashSkinBlue;
		}
	}

	if(MuzzleFlash != None)
		MuzzleFlash.Skins[0] = MuzzleFlashSkin;
}

function float MaxRange()
{
	return ProjectileClass.Default.Speed * ProjectileClass.Default.LifeSpan;
}

defaultproperties
{
     MuzzleFlashSkinRed=FinalBlend'EXTREMES.Projectiles.SentinelMuzFlashRedFB'
     MuzzleFlashSkinBlue=FinalBlend'EXTREMES.Projectiles.SentinelMuzFlashFB'
     MuzzleFlashSkin=FinalBlend'EXTREMES.Projectiles.SentinelMuzFlashRedFB'
     RedProjectileClass=Class'SENTINELSTEROIDS.baSentinelProjectileRed'
     BlueProjectileClass=Class'SENTINELSTEROIDS.baSentinelProjectile'
     FireRate=0.800000
     FireSound=Sound'WeaponSounds.LinkGun.BLinkedFire'
     ProjectileClass=Class'SENTINELSTEROIDS.baSentinelProjectileRed'
     ProjSpawnOffset=56.000000
     MuzzleFlashClass=Class'XEffects.LinkMuzFlashProj3rd'
     FlashOffset=(X=-12.000000)
     FlashScale=1.000000
     Loudness=1.000000
     MaxAmmo=1
     AmmoAmount=1
     AmmoCost=20
     UpgradeName="Pulse Cannon"
     Description="The standard weapon fitted to all Sentinels. It offers a good balance of power, speed and range. It generates its own power, giving it an effectively unlimited quantity of ammunition."
     ActivateSound=Sound'WeaponSounds.LinkGun.SwitchToLinkGun'
}
