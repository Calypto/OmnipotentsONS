//=============================================================================
// baSentinelFlakCannon.
//=============================================================================
class baSentinelDisturberGun extends baSentinelWeapon
	placeable;

function float MaxRange()
{
	return ProjectileClass.Default.Speed * ProjectileClass.Default.LifeSpan;
}

defaultproperties
{
     FireRate=4.200000
     FireSound=Sound'WeaponSounds.LinkGun.BLinkedFire'
     ProjectileClass=Class'SENTINELSTEROIDS.baDisturberProjectile'
     ProjSpawnOffset=56.000000
     Spread=3.000000
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSDisturberAttachment'
     WeaponOffset=(X=450.000000,Y=70.000000)
     MuzzleFlashClass=Class'XEffects.pclflakMuzFlash'
     Loudness=0.200000
     MaxAmmo=1
     AmmoAmount=1
     AmmoCost=160
     UpgradeName="baDisturberGUN"
     Description="Best used in hall ways to cut down fast dodgeing opponets"
     ActivateSound=Sound'2K4MenuSounds.Generic.msfxMouseClick'
}
