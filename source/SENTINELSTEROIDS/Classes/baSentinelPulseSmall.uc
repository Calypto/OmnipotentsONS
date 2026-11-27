//=============================================================================
// SentinelPulseSmall - Default weapon for ceiling Sentinels. Weaker but
// faster than normal pulse.
// http://come.to/MrEvil
//=============================================================================
class baSentinelPulseSmall extends baSentinelPulse;

defaultproperties
{
     MuzzleFlashSkin=FinalBlend'EXTREMES.Projectiles.SentinelMuzFlashFB'
     RedProjectileClass=Class'SENTINELSTEROIDS.baSentinelProjectileRedSmall'
     BlueProjectileClass=Class'SENTINELSTEROIDS.baSentinelProjectileSmall'
     FireRate=0.200000
     FireSound=SoundGroup'WeaponSounds.PainterRifle.PainterRifleFire'
     ProjectileClass=Class'SENTINELSTEROIDS.baSentinelProjectileSmall'
     FlashOffset=(X=0.000000)
     FlashScale=0.500000
     Loudness=0.800000
     TeamIndex=1
     AmmoCost=15
     UpgradeName="Small Pulse Cannon"
     bFitsFloor=False
     bFitsCeiling=True
}
