//=============================================================================
// SentinelMinigun
// http://come.to/MrEvil
//=============================================================================
class baSentinelLinkGun extends baSentinelWeapon;

var() class<baInfernoBeamEffect> RedBeamEffectClass;
var() class<baInfernoBeamEffect> BlueBeamEffectClass;
var() class<baInfernoBeamEffect> BeamEffectClass;

var() float TraceRange;
var() int Damage;
var() float Momentum;
var() class<DamageType> DamageType;

var bool bBarrel;

simulated function SetTeam()
{
	if(TeamIndex == 0)
		BeamEffectClass = RedBeamEffectClass;
	else
		BeamEffectClass = BlueBeamEffectClass;
}

//So the Sentinel knows when it can fire.
function float MaxRange()
{
	return TraceRange;
}

function Projectile FireAt(vector Start, vector BarrelDir, vector Aim)
{
	local Vector HitLocation, HitNormal;
	local Actor A;
	local baInfernoBeamEffect Beam;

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

		A.TakeDamage(Damage, baSentinel.Instigator, HitLocation, Momentum * Aim, DamageType);
	}

	if(bBarrel)
		Start += vect(0, 6, 0) >> rotator(Aim);
	else
		Start -= vect(0, 6, 0) >> rotator(Aim);

	Start += BarrelDir * ProjSpawnOffset;

	Beam = Spawn(BeamEffectClass,,, Start, rotator(HitLocation - Start));
	Beam.Instigator = None;
	Beam.AimAt(HitLocation, HitNormal);

	bBarrel = !bBarrel;

	return None;
}

defaultproperties
{
     RedBeamEffectClass=Class'SENTINELSTEROIDS.baInfernoBeamEffect'
     BlueBeamEffectClass=Class'SENTINELSTEROIDS.baInfernoBeamEffect'
     BeamEffectClass=Class'SENTINELSTEROIDS.baInfernoBeamEffect'
     TraceRange=4000.000000
     Damage=20
     Momentum=60000.000000
     DamageType=Class'SENTINELSTEROIDS.baDamTypeSentinelSSR'
     FireRate=0.200000
     FireSound=Sound'WeaponSounds.Misc.instagib_rifleshot'
     ProjSpawnOffset=70.000000
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSLinkAttachment'
     Loudness=1.000000
     MaxAmmo=1
     AmmoAmount=1
     AmmoCost=100
     UpgradeName="InfernoCannon"
     Description="Based on the enhanced version of the ASMD Shock-Rifle technology licensed from Liandri Corp, this attachment is the most powerful that Evil Corp. has to offer. It has an unlimited supply of ammo thanks to the powerful shock-core. Being able to draw on the internal power supply of the Sentinel itself makes it even more powerful than Liandri's hand-held version."
     ActivateSound=Sound'WeaponSounds.ShockRifle.SwitchToShockRifle'
     bFitsFloor=False
     bFitsCeiling=True
}
