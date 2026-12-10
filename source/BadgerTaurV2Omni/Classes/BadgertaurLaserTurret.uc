//=============================================================================
// BadgertaurLaserTurret.
//=============================================================================
class BadgertaurLaserTurret extends MinotaurSecondaryTurret;

// Trace from the vehicle (Base): native line checks skip the source actor and its Owner chain,
// so the beam passes through the Megabadger's own hull. Turret drivers have no collision.
function TraceFire(Vector Start, Rotator Dir)
{
	local Vector X, End, HitLocation, HitNormal;
	local Actor Other, Tracer;

	X = Vector(Dir);
	End = Start + TraceRange * X;

	Tracer = Base;
	if (Tracer == None)
		Tracer = self;
	Other = Tracer.Trace(HitLocation, HitNormal, End, Start, true);

	if (Other == None)
	{
		HitLocation = End;
		HitNormal = vect(0,0,0);
	}
	else if (!Other.bWorldGeometry)
	{
		Other.TakeDamage(DamageMin + Rand(DamageMax - DamageMin), Instigator, HitLocation, Momentum * X, DamageType);
		HitNormal = vect(0,0,0);
	}

	HitCount++;
	LastHitLocation = HitLocation;
	SpawnHitEffects(Other, HitLocation, HitNormal);
}

// Stock CanAttack traces from the gun and treats the own hull as a friendly in the way.
function bool CanAttack(Actor Other)
{
	local Vector HitLocation, HitNormal;
	local Actor HitActor, Tracer;

	if (Instigator == None || Instigator.Controller == None || VSize(Instigator.Location - Other.Location) > MaxRange()
		|| !Instigator.Controller.LineOfSightTo(Other))
		return false;

	CalcWeaponFire();
	Tracer = Base;
	if (Tracer == None)
		Tracer = self;
	HitActor = Tracer.Trace(HitLocation, HitNormal, Other.Location + Other.CollisionHeight * vect(0,0,0.8), WeaponFireLocation, true);

	return HitActor == None || HitActor == Other || Pawn(HitActor) == None || Pawn(HitActor).Controller == None
		|| !Instigator.Controller.SameTeamAs(Pawn(HitActor).Controller);
}

defaultproperties
{
     YawBone="MiniGunBase"
     YawStartConstraint=57344.000000
     YawEndConstraint=8192.000000
     PitchBone="MinigunBarrel"
     PitchUpLimit=12000
     PitchDownLimit=56000
     WeaponFireAttachmentBone="MinigunFire"
     WeaponFireOffset=0.000000
     DualFireOffset=0.000000
     RedSkin=Texture'MoreBadgers.Badgertaur.BadgertaurRed'
     BlueSkin=Texture'MoreBadgers.Badgertaur.BadgertaurBlue'
     DamageType=Class'BadgerTaurV2Omni.MegabadgerLaserKill'
     Mesh=SkeletalMesh'Badger_Ani.BadgerMinigun'
     DrawScale=2.000000
}
