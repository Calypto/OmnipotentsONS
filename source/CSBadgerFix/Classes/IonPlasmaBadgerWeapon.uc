//=============================================================================
// IonPlasmaBadgerWeapon.
//=============================================================================
class IonPlasmaBadgerWeapon extends IonTankTeamColorWeapon;

var() vector FireImpulse;
var bool bSweepIdle; // Tick is off because nobody is standing on the vehicle

// Called by the vehicle's Attach() when a pawn lands on it.
function RiderAttached()
{
	local coords WeaponBoneCoords;

	if ( !bSweepIdle )
		return;

	bSweepIdle = false;
	WeaponBoneCoords = GetBoneCoords(YawBone);
	OldDir = WeaponBoneCoords.XAxis;
	Enable('Tick');
}

// Knocks pawns standing on the vehicle off when the barrel sweeps into them. Replaces ONSHoverTankCannon's
// version, which runs all the time. Same as BadgerTurret.Tick: it turns itself off when there is nobody to
// knock off, and RiderAttached() turns it back on.
function Tick(float Delta)
{
	local int i;
	local bool bHasRiders, bCanSweep;
	local Vehicle V;
	local xPawn P;
	local vector NewDir, PawnDir;
	local coords WeaponBoneCoords;

	V = Vehicle(Base);
	if ( V == None )
		return;

	WeaponBoneCoords = GetBoneCoords(YawBone);
	NewDir = WeaponBoneCoords.XAxis;
	bCanSweep = (V.Controller != None) && (NewDir.Z < 0.9);

	for ( i=0; i<V.Attached.Length; i++ )
	{
		P = xPawn(V.Attached[i]);
		if ( (P != None) && (P != V.Driver) )
		{
			bHasRiders = true;
			if ( bCanSweep && (P.Physics != PHYS_None) )
			{
				PawnDir = P.Location - WeaponBoneCoords.Origin;
				PawnDir.Z = 0;
				PawnDir = Normal(PawnDir);
				if ( ((PawnDir.X <= NewDir.X) && (PawnDir.X > OldDir.X))
					|| ((PawnDir.X >= NewDir.X) && (PawnDir.X < OldDir.X)) )
				{
					if ( ((PawnDir.Y <= NewDir.Y) && (PawnDir.Y > OldDir.Y))
						|| ((PawnDir.Y >= NewDir.Y) && (PawnDir.X < OldDir.Y)) )
					{
						P.SetPhysics(PHYS_Falling);
						P.Velocity = WeaponBoneCoords.YAxis;
						if ( ((NewDir - OldDir) Dot WeaponBoneCoords.YAxis) < 0 )
							P.Velocity *= -1;
						P.Velocity = 500 * (P.Velocity + 0.3*NewDir);
						P.Velocity.Z = 200;
					}
				}
			}
		}
	}
	OldDir = NewDir;

	// Only the Ion Badger calls RiderAttached(). On any other vehicle, Tick has to stay on.
	if ( !bHasRiders && (IonPlasmaBadger(V) != None) )
	{
		bSweepIdle = true;
		Disable('Tick');
	}
}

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
