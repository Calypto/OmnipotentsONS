
class CSNephthysGravityVortex extends NephthysGravityVortex;

// Physics modes Attract affects: one bit per EPhysics value (same set as NephthysPointSingularity)
const ATTRACT_PHYSICS_MODES = 0xEA5E;

var CSNephthys OwnerVehicle;

// simulated: ProcessTouch calls this on clients too (touch explosion effect)
simulated function bool ShouldSuckActor(Actor Other)
{
    local Pawn P;

    // covers vehicles too: Vehicle extends Pawn
    P = Pawn(Other);
    if(P == None || Instigator == None)
        return true;

    if(Instigator.Controller != None)
        return Instigator.Controller.GetTeamNum() != P.GetTeamNum();

    // Clients don't get other players' controllers, but Instigator (Projectile.bReplicateInstigator)
    // and its team (Vehicle.Team) are replicated. The server keeps the old no-controller rule.
    if(Role < ROLE_Authority)
        return Instigator.GetTeamNum() != P.GetTeamNum();

    return true;
}

function RecordDamage(actor victim, float dmg)
{
    if(OwnerVehicle != None)
        OwnerVehicle.RecordDamage(victim, dmg);
}


simulated function ProcessTouch(Actor Other, Vector HitLocation)
{
	if (SuckingStartTime > 0 && ShouldSuckActor(Other))
	{
		if (Vehicle(Other) != None && Vehicle(Other).bSpawnProtected)
			Vehicle(Other).bSpawnProtected = False; // if it can get sucked in, it should die

		Spawn(class'ONSShockTankShockExplosion');
		PlaySound(ImpactSound, SLOT_Interact);
		HurtRadius(TouchDamage * (0.15 * VortexLevel + 0.55), 0.5 * DamageRadius, TouchDamageType, MomentumTransfer * (0.15 * VortexLevel + 0.55), Location);
		AttractionInverseTime = Level.TimeSeconds;
	}
}

/**
Attract nearby actors. Same effect as NephthysPointSingularity.Attract, plus the
team filter: pawns on the instigator's team are left alone.
*/
simulated function Attract(float DeltaTime, float RadiusScale, float StrengthScale)
{
	local int TeamNum;

	TeamNum = -1; // no team filter
	if (Instigator != None && Instigator.Controller != None)
		TeamNum = Instigator.Controller.GetTeamNum();

	AttractActors(self, DeltaTime, AttractionRadius * RadiusScale, AttractionStrength * StrengthScale, TeamNum);
}

/**
Shared attraction loop for the Dark Nephthys singularity and vortex.

The collision octree does the radius search in C++ (CollidingActors). Only colliding actors
are found: on clients, non-colliding effects such as gibs are not pulled in.
At these radii most of what the octree returns is static geometry (static meshes, volumes)
with PHYS_None, so that is rejected first with the fewest tokens, and the per-actor work is
inlined (no script call per attracted actor).

TeamNum: pawns whose GetTeamNum() equals it are skipped, -1 disables the check.
*/
simulated static final function AttractActors(NephthysPointSingularity S, float DeltaTime, float Radius, float Strength, int TeamNum)
{
	local Actor A;
	local Pawn P;
	local vector SLoc, Dir, Attraction;
	local float Dist;

	SLoc = S.Location;

	foreach S.CollidingActors(class'Actor', A, Radius, SLoc)
	{
		if (A.Physics == PHYS_None)
			continue;

		// physics mode filter; the Role test only rejects anything on clients (replicated actors are simulated there)
		if ((1 << A.Physics & ATTRACT_PHYSICS_MODES) == 0 || A.Location == SLoc || A.Role != ROLE_Authority && !A.bNetTemporary)
			continue;

		Dir = SLoc - A.Location;
		Dist = VSize(Dir);
		if (Dist > Radius)
			continue;

		P = Pawn(A);
		if (P != None && TeamNum >= 0 && P.GetTeamNum() == TeamNum)
			continue;

		// normalize Dir and scale it in one multiply
		Attraction = Dir * (Strength * Square(1 - Dist / Radius) / Dist);

		if (P != None)
		{
			if (P.Physics == PHYS_Walking)
			{
				if (P.PhysicsVolume.Gravity dot Attraction < -100)
					P.SetPhysics(PHYS_Falling);
			}
			else if (P.Physics == PHYS_Ladder)
			{
				if (P.OnLadder != None && vector(P.OnLadder.WallDir) dot Attraction < -100)
					P.SetPhysics(PHYS_Falling);
			}
			else if (P.Physics == PHYS_Spider)
			{
				if (P.Floor dot Attraction > 1000)
					P.SetPhysics(PHYS_Falling);
			}
		}

		// check this after the pawn part, in case physics changed
		if (A.Physics == PHYS_Karma || A.Physics == PHYS_KarmaRagdoll)
			A.KAddImpulse(DeltaTime * 10 * Sqrt(A.KGetMass()) * Attraction, vect(0,0,0));
		else if (P == None && NephthysPointSingularity(A) != None && Dist < 3 * (S.CollisionRadius + A.CollisionRadius))
			A.Velocity -= DeltaTime * Attraction / Sqrt(A.Mass);
		else
			A.Velocity += DeltaTime * Attraction / Sqrt(A.Mass);
	}
}

function DischargeLightningAt(Actor Target, float DamageAmount)
{
	local xEmitter DischargeEffect;
	local vector HL, HN;

	if (Target != None)
	{
		if (!Target.TraceThisActor(HL, HN, Target.Location, Location))
		{
			HL = Target.Location;
		}

		DischargeEffect = Spawn(class'NephthysSingularityDischarge',,, Location, rotator(HL - Location));
		if (DischargeEffect != None)
			DischargeEffect.mSpawnVecA = HL;

		if (Instigator == None || Instigator.Controller == None)
			Target.SetDelayedDamageInstigatorController(InstigatorController);

        if(Instigator != None && Instigator.Controller != None && Pawn(Target) != None 
        && Instigator.Controller.GetTeamNum() == Pawn(Target).GetTeamNum())
            DamageAmount = 0;

        RecordDamage(Target, DamageAmount);
		Target.TakeDamage(DamageAmount, Instigator, HL, vect(0,0,0), LightningDamageType);
	}
}

simulated function HurtRadius(float DamageAmount, float DamageRadius, class<DamageType> DamageType, float Momentum, vector HitLocation)
{
	local Actor Victims;
	local float damageScale, momentumScale, dist;
	local vector dir;
    local float dmg;

	if (bHurtEntry)
		return;

	bHurtEntry = true;
	foreach VisibleCollidingActors(class'Actor', Victims, 2 * DamageRadius, HitLocation)
	{
		if (Victims != self && Hurtwall != Victims && (Victims.Role == ROLE_Authority || Victims.bNetTemporary) && !Victims.IsA('FluidSurfaceInfo'))
		{
			dir = Victims.Location - HitLocation;
			dist = FMax(1, VSize(dir));
			dir = dir / dist;
			damageScale   = 1 - FClamp((dist - Victims.CollisionRadius) /      DamageRadius,  0, 1);
			momentumScale = 1 - FClamp((dist - Victims.CollisionRadius) / (2 * DamageRadius), 0, 1);

			if (Instigator == None || Instigator.Controller == None)
				Victims.SetDelayedDamageInstigatorController(InstigatorController);
			if (Victims == LastTouched)
				LastTouched = None;

			dmg = FMax(0.001, damageScale * DamageAmount);
            RecordDamage(Victims, dmg);
			Victims.TakeDamage(dmg, Instigator, Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * dir, momentumScale * Momentum * dir, DamageType);
			if (Vehicle(Victims) != None && Vehicle(Victims).Health > 0)
				Vehicle(Victims).DriverRadiusDamage(DamageAmount, DamageRadius, InstigatorController, DamageType, Momentum, HitLocation);

		}
	}
	if (LastTouched != None && LastTouched != self && LastTouched.Role == ROLE_Authority && !LastTouched.IsA('FluidSurfaceInfo'))
	{
		Victims = LastTouched;
		LastTouched = None;
		dir = Victims.Location - HitLocation;
		dist = FMax(1, VSize(dir));
		dir = dir / dist;
		damageScale   = FMax(Victims.CollisionRadius / (Victims.CollisionRadius + Victims.CollisionHeight), 1 - FMax(0, (dist - Victims.CollisionRadius) /      DamageRadius ));
		momentumScale = FMax(Victims.CollisionRadius / (Victims.CollisionRadius + Victims.CollisionHeight), 1 - FMax(0, (dist - Victims.CollisionRadius) / (2 * DamageRadius)));

		if (Instigator == None || Instigator.Controller == None)
			Victims.SetDelayedDamageInstigatorController(InstigatorController);

        RecordDamage(Victims, damageScale * DamageAmount);
		Victims.TakeDamage(damageScale * DamageAmount, Instigator, Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * dir, momentumScale * Momentum * dir, DamageType);
		if (Vehicle(Victims) != None && Vehicle(Victims).Health > 0)
        {
			Vehicle(Victims).DriverRadiusDamage(DamageAmount, DamageRadius, InstigatorController, DamageType, Momentum, HitLocation);
        }
	}

	bHurtEntry = false;
}

defaultproperties
{
}