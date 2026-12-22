//=============================================================================
// SentinelFlamethrower - Throws flame.
// http://come.to/MrEvil
//=============================================================================
class baSentinelicegun extends baSentinelWeapon;

var() class<Projectile> RedProjectileClass;
var() class<Projectile> BlueProjectileClass;
var() class<DamageType> DamageType;

function Projectile FireAt(vector Start, vector BarrelDir, vector Aim)
{
	local Projectile Proj;
	local Vector RealStartProj, Y, Z;
        local Vector HitLocation, HitNormal;
	local Actor A;

	if(AmmoAmount < 1)
		return None;

	AmmoAmount -= AmmoPerFire;

        SetTeam();
	PlaySound(FireSound);
	baSentinel.MakeNoise(Loudness);

	FlashCount++;

	if(Level.NetMode != NM_DedicatedServer)
		FlashMuzzleFlash();

	foreach TraceActors(class'Actor', A, HitLocation, HitNormal, Start + Aim)
	{
		if(A == None)
			continue;

		if(A.bWorldGeometry)
			break;

		//Don't hit ownbaShield or instigator or self.
		if(A == baSentinel || (A.Owner == baSentinel && !A.IsA('Projectile')) || A == baSentinel.Instigator)
			continue;

		if(!A.bProjTarget)
			continue;

	}

	Y = vect(0, 1, 0) >> rotator(Aim);
	Z = vect(0, 0, 1) >> rotator(Aim);

	Start += Z * 5;

	RealStartProj = Start;

	Proj = baSentinel.Spawn(ProjectileClass, baSentinel,, RealStartProj + (BarrelDir * ProjSpawnOffset), rotator(Aim));

	if(Proj != None)
		Proj.InstigatorController = baSentinel.InstigatorController;

	return Proj;
}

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
     ProjectileClass=Class'SENTINELSTEROIDS.baSentinelFireProjBlue'
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSiceAttachment'
     Loudness=0.500000
     MaxAmmo=1
     AmmoAmount=1
     bNoAnim=True
     bFlame=True
     AmmoCost=40
     UpgradeName="Flamethrower"
     Description="Recommended for use where the Sentinel is expected to encounter enemies in close quarters, the flamethrower attachment has proven to be very effective against the hordes of Skaarj pupae encountered in some locations.||The flamethrower contains a highly efficient miniature electrolytic reactor capable of creating fuel literally from thin air."
     ActivateSound=Sound'WeaponSounds.LightningGun.LightningGunChargeUp'
     bFitsFloor=False
     bFitsCeiling=True
}
