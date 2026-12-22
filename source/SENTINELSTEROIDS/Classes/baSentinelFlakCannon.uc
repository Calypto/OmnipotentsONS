//=============================================================================
// baSentinelFlakCannon.
//=============================================================================
class baSentinelFlakCannon extends baSentinelWeapon;

var() float TraceRange;
var() class<DamageType> DamageType;

function float MaxRange()
{
	return ProjectileClass.Default.Speed * ProjectileClass.Default.LifeSpan;
}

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

	foreach TraceActors(class'Actor', A, HitLocation, HitNormal, Start + Aim * TraceRange, Start)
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

defaultproperties
{
     FireRate=0.800000
     FireSound=SoundGroup'WeaponSounds.BioRifle.BioRifleFire'
     ProjectileClass=Class'SENTINELSTEROIDS.baSentinelFlakShell'
     ProjSpawnOffset=56.000000
     Spread=0.040000
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSFlakAttachment'
     WeaponOffset=(X=450.000000,Y=70.000000)
     MuzzleFlashClass=Class'XEffects.pclflakMuzFlash'
     Loudness=0.200000
     MaxAmmo=1
     AmmoAmount=1
     AmmoCost=60
     UpgradeName="FlakCannon"
     Description="Best used in hall ways to cut down fast dodgeing opponets"
     ActivateSound=Sound'2K4MenuSounds.Generic.msfxMouseClick'
}
