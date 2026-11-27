//=============================================================================
// baSentinelFlakCannon.
//=============================================================================
class baSentinelBioGun extends baSentinelWeapon
	placeable;

function float MaxRange()
{
	return ProjectileClass.Default.Speed * ProjectileClass.Default.LifeSpan;
}

defaultproperties
{
     FireRate=0.220000
     FireSound=Sound'WeaponSounds.LinkGun.BLinkedFire'
     ProjectileClass=Class'SENTINELSTEROIDS.baBioGlob'
     ProjSpawnOffset=56.000000
     Spread=0.120000
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSBioAttachment'
     WeaponOffset=(X=450.000000,Y=70.000000)
     MuzzleFlashClass=Class'XEffects.pclflakMuzFlash'
     Loudness=0.200000
     MaxAmmo=1
     AmmoAmount=1
     AmmoCost=60
     UpgradeName="BIOGUN"
     Description="Best used in hall ways to cut down fast dodgeing opponets"
     ActivateSound=Sound'2K4MenuSounds.Generic.msfxMouseClick'
}
