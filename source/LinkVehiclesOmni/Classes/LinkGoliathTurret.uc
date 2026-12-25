// ============================================================================
// Link Goliath laser turret: LinkTank3's laser turret, firing through its own hull.
// ============================================================================
class LinkGoliathTurret extends LinkTank3TertiaryTurret;

// Stock ONSWeapon.CalcWeaponFire, but starting at the muzzles as they are drawn. The barrels sit above the bone, and
// DrawScale3D stretches the gun upwards after it's aimed, so the stock math misses them, more so when aiming up or down.
simulated function CalcWeaponFire()
{
	local vector Muzzle;

	// The barrels are at Y 3.0 and -5.2, 9.8 above the bone
	Muzzle.X = WeaponFireOffset;
	Muzzle.Y = DualFireOffset - 1.1;
	Muzzle.Z = 9.8;
	Muzzle = (Muzzle >> CurrentAim) * DrawScale3D;

	WeaponFireLocation = GetBoneCoords(WeaponFireAttachmentBone).Origin + (Muzzle >> Rotation);
	WeaponFireRotation = rotator(vector(CurrentAim) >> Rotation);
}

// Traces skip the tracing actor, so running the trace from the tank (Base) lets the laser pass its own hull
function TraceFire(vector Start, rotator Dir)
{
	local vector X, End, HitLocation, HitNormal;
	local Actor Other, Tracer;
	local int NumLinks;

	// BaseTank is set in Fire, which always runs first
	if (BaseTank != None)
		NumLinks = BaseTank.Links;

	Tracer = Base;
	if (Tracer == None)
		Tracer = self;

	X = vector(Dir);
	End = Start + TraceRange * X;
	Other = Tracer.Trace(HitLocation, HitNormal, End, Start, true);

	if (Other == None)
	{
		HitLocation = End;
		HitNormal = vect(0,0,0);
	}
	else if (!Other.bWorldGeometry)
	{
		Other.TakeDamage(AdjustLinkDamage(NumLinks, Other, DamageMin + Rand(DamageMax - DamageMin)), Instigator, HitLocation, Momentum * X, DamageType);
		HitNormal = vect(0,0,0);
	}

	HitCount++;
	LastHitLocation = HitLocation;
	// Replicate the hit this frame, or a quick tap can lose its beam on clients
	NetUpdateTime = Level.TimeSeconds - 1;
	SpawnHitEffects(Other, HitLocation, HitNormal);
}

// Stock ONSWeapon.CanAttack (instant hit), with the friendly-in-the-way trace run from the tank
// so bots don't treat their own hull as a teammate blocking the shot
function bool CanAttack(Actor Other)
{
	local vector HitLocation, HitNormal;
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

// ============================================================================

defaultproperties
{
     WeaponFireOffset=86.000000 // barrel length, LinkTank3 uses 150
     DualFireOffset=4.100000
     DamageType=Class'LinkVehiclesOmni.DamTypeLinkGoliathLasers'
}
