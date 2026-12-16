//=============================================================================
// IonPlasmaBadgerWeapon.
//=============================================================================
class IonPlasmaBadgerWeapon extends IonTankTeamColorWeapon;

var() vector FireImpulse;

function TraceFire(Vector Start, Rotator Dir)
{
	Super.TraceFire(Start, Dir);
	Pawn(Base).KAddImpulse(FireImpulse >> Dir, Start, 'TurretSpawn');
}

// FlashMuzzleFlash
// Same as ONSHoverTank_IonPlasma_Weapon's, without PlayAnim('Fire'): the badger turret
// mesh has no Fire sequence. The cheap checks come before the IsAltFire call.
simulated event FlashMuzzleFlash()
{
	super(ONSHoverTankCannon).FlashMuzzleFlash();

	if (Level.NetMode != NM_DedicatedServer && BeamCount != OldBeamCount && !IsAltFire())
	{
		OldBeamCount = BeamCount;
		super(ONSHoverTankCannon).ShakeView();
	}
}

// IsAltFire
// Stock version reads Instigator unchecked; on clients the weapon can update
// before its Instigator has replicated (or after it was cleared).
simulated function bool IsAltFire()
{
	if (Instigator != None && Instigator.IsLocallyControlled())
		return bIsAltFire;

	return bFireMode;
}

defaultproperties
{
     FireImpulse=(X=-150000.000000)
     BeamEffectClass=Class'CSBadgerFix.IonPlasmaBadgerBeamFire'
     YawBone="BadgerTurret"
     PitchBone="TurretBarrel"
     WeaponFireAttachmentBone="TurretFire"
     WeaponFireOffset=80.000000
     RedSkin=Shader'MoreBadgers.IonBadger.IonBadgerRedShader'
     BlueSkin=Shader'MoreBadgers.IonBadger.IonBadgerBlueShader'
     FireInterval=2.000000
     AltFireInterval=0.000000
     Mesh=SkeletalMesh'CSBadgerFix.BadgerTurret'
     bSelected=True
}
