//=============================================================================
// baSentinelFlakCannon.
//=============================================================================
class baSentinelRockGUN extends baSentinelWeapon
	placeable;

var() class<DamageType> DamageType;

function float MaxRange()
{
	return ProjectileClass.Default.Speed * ProjectileClass.Default.LifeSpan;
}

function Projectile FireAt(vector Start, vector BarrelDir, vector Aim)
{
	local Projectile Proj;
	local Vector RealStartProj, Y, Z;

	if(AmmoAmount < 1)
		return None;

	AmmoAmount -= AmmoPerFire;

        SetTeam();
	PlaySound(FireSound);
	baSentinel.MakeNoise(Loudness);

	FlashCount++;

	if(Level.NetMode != NM_DedicatedServer)
		FlashMuzzleFlash();

	Y = vect(0, 1, 0) >> rotator(Aim);
	Z = vect(0, 0, 1) >> rotator(Aim);

	Start += Z * 5;

	RealStartProj = Start;

	Proj = baSentinel.Spawn(ProjectileClass, baSentinel,, RealStartProj + (BarrelDir * ProjSpawnOffset), rotator(Aim));

	if(Proj != None)
		Proj.InstigatorController = baSentinel.InstigatorController;

	return Proj;
}

defaultproperties
{
     FireRate=0.300000
     FireSound=Sound'WeaponSounds.LinkGun.BLinkedFire'
     ProjectileClass=Class'SENTINELSTEROIDS.baONSMASRocketP'
     ProjSpawnOffset=56.000000
     Spread=0.310000
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSRockAttachment'
     WeaponOffset=(X=350.000000,Y=70.000000)
     MuzzleFlashClass=Class'XEffects.pclflakMuzFlash'
     Loudness=0.200000
     MaxAmmo=1
     AmmoAmount=1
     AmmoCost=60
     UpgradeName="BigRocketLauncher"
     Description="Best used in hall ways to cut down fast dodgeing opponets"
     ActivateSound=Sound'2K4MenuSounds.Generic.msfxMouseClick'
}
