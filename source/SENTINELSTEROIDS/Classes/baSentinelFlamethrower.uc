//=============================================================================
// SentinelFlamethrower - Throws flame.
// http://come.to/MrEvil
//=============================================================================
class baSentinelFlamethrower extends baSentinelWeapon;

var() class<Projectile> RedProjectileClass;
var() class<Projectile> BlueProjectileClass;

simulated function SetTeam()
{
	if(TeamIndex == 0)
		ProjectileClass = RedProjectileClass;
	else
		ProjectileClass = BlueProjectileClass;
}

function float MaxRange()
{
	return 1150;
}

defaultproperties
{
     RedProjectileClass=Class'SENTINELSTEROIDS.baSentinelFireProj'
     BlueProjectileClass=Class'SENTINELSTEROIDS.baSentinelFireProjBlue'
     FireRate=0.050000
     ProjectileClass=Class'SENTINELSTEROIDS.baSentinelFireProj'
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSFlameAttachment'
     WeaponOffset=(X=320.000000,Y=-25.000000)
     Loudness=0.500000
     MaxAmmo=1
     AmmoAmount=1
     bNoAnim=True
     bFlame=True
     AmmoCost=30
     UpgradeName="Flamethrower"
     Description="Recommended for use where the Sentinel is expected to encounter enemies in close quarters, the flamethrower attachment has proven to be very effective against the hordes of Skaarj pupae encountered in some locations.||The flamethrower contains a highly efficient miniature electrolytic reactor capable of creating fuel literally from thin air."
     ActivateSound=Sound'WeaponSounds.LightningGun.LightningGunChargeUp'
}
