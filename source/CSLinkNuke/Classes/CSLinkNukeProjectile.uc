//class CSLinkNukeProjectile extends RocketProj;
class CSLinkNukeProjectile extends Projectile;

#exec AUDIO IMPORT FILE=Sounds\YEAAAHHHnukeMedQuality.wav

var	xEmitter SmokeTrail;
var Effects Corona;

var() vector ShakeRotMag;           // how far to rot view
var() vector ShakeRotRate;          // how fast to rot view
var() float  ShakeRotTime;          // how much time to rot the instigator's view
var() vector ShakeOffsetMag;        // max view offset vertically
var() vector ShakeOffsetRate;       // how fast to offset view vertically
var() float  ShakeOffsetTime;       // how much time to offset vie

var() float SuckAmount;
var() float SuckScale;
var() int CoreDamage;
var() int NodeDamage;

// Fraction of damage/momentum lost at the edge of DamageRadius (linear from the
// victim's collision edge). 0 = full damage everywhere, 1 = stock HurtRadius falloff.
var() float DamageFalloff;

// Server-side settings, read from the MutUseLinkNuke config at spawn.
var bool bHealNodes, bHealPlayers, bHealVehicles, bFlipNodes;

// Shooter's team, captured at spawn. The shooter can die before the nuke lands, and a dead
// pawn's GetTeamNum() is 255, which would turn every team check upside down.
// 255 = no team (non-team game, or no instigator). Replicated for the sphere colour.
var byte InstTeam;

replication
{
	reliable if ( bNetInitial && Role == ROLE_Authority )
		InstTeam;
}

simulated function Destroyed()
{
	if ( SmokeTrail != None )
		SmokeTrail.mRegen = false; // let the existing smoke fade; xEmitter then destroys itself
	if ( Corona != None )
		Corona.Destroy();
}

// Config and team must be captured here, not in PostBeginPlay. If the projectile spawns already
// overlapping something (e.g. fired at your feet while standing on a power node),
// SpawnActor's encroachment check calls Touch -> ProcessTouch -> Explode BEFORE
// PostBeginPlay runs. BeginPlay is the last event that runs ahead of that check.
// Not simulated: only the server needs it (net clients absorb it).
// Actor.BeginPlay is empty and Projectile doesn't override it, so no Super call.
function BeginPlay()
{
	Damage = class'MutUseLinkNuke'.default.Damage;
	CoreDamage = class'MutUseLinkNuke'.default.CoreDamage;
	NodeDamage = class'MutUseLinkNuke'.default.NodeDamage;
	bHealNodes = class'MutUseLinkNuke'.default.bHealNodes;
	bHealPlayers = class'MutUseLinkNuke'.default.bHealPlayers;
	bHealVehicles = class'MutUseLinkNuke'.default.bHealVehicles;
	bFlipNodes = class'MutUseLinkNuke'.default.bFlipNodes;

	if ( Instigator != None )
	{
		InstTeam = Instigator.GetTeamNum();
		// Projectile.PostBeginPlay sets this too, but too late for a spawn-time explosion
		// (DriverRadiusDamage bails out without it).
		InstigatorController = Instigator.Controller;
	}
}

simulated function PostBeginPlay()
{
	// Already detonated during Spawn (see BeginPlay).
	if ( bDeleteMe || IsInState('Dying') )
		return;

	Velocity = Speed * vector(Rotation);
	if ( PhysicsVolume.bWaterVolume )
		Velocity *= 0.6;

	Super.PostBeginPlay();
}

// Trail/corona are spawned here rather than in PostBeginPlay: this runs after
// PostBeginPlay on the server/standalone, and after the initial replicated properties
// (and PostNetReceive) on net clients, so bHidden reliably tells whether the projectile
// already exploded during Spawn (point-blank).
// Actor.PostNetBeginPlay is empty and Projectile doesn't override it, so no Super call.
simulated function PostNetBeginPlay()
{
	if ( !bHidden && Level.NetMode != NM_DedicatedServer )
	{
		SmokeTrail = Spawn(class'RocketTrailSmoke', self);
		Corona = Spawn(class'RocketCorona', self);
	}
}

// Net clients only (bNetNotify). The server hides the nuke when it detonates. If our copy
// didn't detonate by itself (it exploded before we saw it, was shot or fell out of the world
// server-side, or missed a touch the server registered), play the blast now.
// Dying overrides this, so it fires at most once.
simulated event PostNetReceive()
{
	if ( bHidden )
		Explode(Location, vect(0,0,1));
}

simulated function ProcessTouch(Actor Other, Vector HitLocation)
{
	if ( Other != Instigator )
		Explode(HitLocation, vect(0,0,1));
}

function TakeDamage( int Damage, Pawn InstigatedBy, Vector HitLocation, Vector Momentum, class<DamageType> DamageType )
{
	if ( Damage <= 0 )
		return;

	// Nobody to credit with a deny (world damage, or an attacker that no longer exists).
	if ( InstigatedBy == None )
	{
		Explode(Location, vect(0,0,1));
		return;
	}

	// The shooter (also from a vehicle or turret they entered since firing) and their team
	// can't shoot it down.
	if ( InstigatedBy == Instigator || (InstigatorController != None && InstigatedBy.Controller == InstigatorController)
		|| (InstTeam != 255 && InstigatedBy.GetTeamNum() == InstTeam) )
		return;

	if ( PlayerController(InstigatorController) != None )
		PlayerController(InstigatorController).PlayRewardAnnouncement('Denied', 1, true);
	if ( PlayerController(InstigatedBy.Controller) != None )
		PlayerController(InstigatedBy.Controller).PlayRewardAnnouncement('Denied', 1, true);

	Spawn(class'SmallRedeemerExplosion',,, HitLocation, rot(16384,0,0));
	SetCollision(false, false, false);
	Destroy();
}

simulated function Landed( vector HitNormal )
{
	Explode(Location, HitNormal);
}

// No Super call: Projectile.HitWall would hit Wall with unconditional, team-blind damage
// and call Explode itself. (It never actually ran: singular blocks it from inside this
// singular function.)
simulated singular function HitWall(vector HitNormal, actor Wall)
{
	Explode(Location, HitNormal);
}

// Below KillZ, physProjectile raises this every tick without moving the projectile, so it
// must stop physics (Explode does) or it would detonate again every tick.
simulated event FellOutOfWorld(eKillZType KillType)
{
	Explode(Location, vect(0,0,1));
}

// Runs on the server and on every client; each plays its own sound and sphere.
simulated function Explode(vector HitLocation, vector HitNormal)
{
	local CSLinkNukeSphere Sphere;

	// Take the nuke out of the world first so nothing can touch, deny or re-detonate it
	// while its blast is applied. Done here rather than in Dying.BeginState because that
	// is server-only, and the client copy needs the same treatment.
	bHidden = true;
	AmbientSound = None; // flight sound
	SetPhysics(PHYS_None);
	SetCollision(false, false, false);
	if ( SmokeTrail != None )
	{
		SmokeTrail.mRegen = false;
		SmokeTrail = None;
	}
	if ( Corona != None )
	{
		Corona.Destroy();
		Corona = None;
	}
	// Keeps SetInitialState in Dying after a spawn-time explosion.
	InitialState = 'Dying';

	// Called from a simulated function, so this sound is local only (each client plays its own).
	PlaySound(sound'CSLinkNuke.YEAAAHHHnukeMedQuality',, 2.5 * TransientSoundVolume);
	if ( EffectIsRelevant(HitLocation, false) )
	{
		// No rotation passed: the sphere randomizes its own in PostBeginPlay.
		if ( InstTeam == 1 )
			Sphere = Spawn(class'CSLinkNuke.CSLinkNukeSphereBlue',,, HitLocation);
		else
			Sphere = Spawn(class'CSLinkNuke.CSLinkNukeSphere',,, HitLocation);

		// Sphere peaks at ScaleInterp.Mid (1.0), so this makes its peak radius == DamageRadius.
		if ( Sphere != None )
			Sphere.SetDrawScale3D(vect(1,1,1) * (DamageRadius / Sphere.MeshRadius));
	}

	if ( Role == ROLE_Authority )
	{
		HurtRadius(Damage, DamageRadius, MyDamageType, MomentumTransfer, HitLocation);
		MakeNoise(1.0);
	}

	GotoState('Dying');
}

/*
function ApplyMomentum(vector HitLocation, float Radius, float Momentum)
{
    local actor Victims;
    local float damageScale, dist;
	local vector momentumDir;
    local float appliedMomentum;

    foreach VisibleCollidingActors( class 'Actor', Victims, Radius, HitLocation )
	{
        appliedMomentum = momentum;
        if(Vehicle(Victims) != None)
            appliedMomentum = momentum*10.0;

        momentumDir = Victims.Location - HitLocation;
			dist = FMax(1,VSize(momentumDir));
			momentumDir = momentumDir/dist;
			damageScale = 1 - FMax(0,(dist - Victims.CollisionRadius)/Radius);
			Victims.TakeDamage
			(
				0,
				Instigator,
				Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * momentumDir,
				(damageScale * Momentum * momentumDir),
				class'DamageType'
			);
    }
}
*/

// Server only. One sweep does both damage and healing. Rules, evaluated for every victim:
//  - friendly pawns/vehicles/turrets (and the shooter) get a healer instead of damage
//  - friendly cores/nodes are skipped
//  - enemy vehicles take 10x damage and momentum
//  - enemy power cores take CoreDamage
//  - enemy, non-neutral power nodes take NodeDamage
//  - node energy spheres are skipped: they forward damage to their node, which is hit itself
//  - everything else takes DamageAmount / Momentum
// Mild distance falloff on damage and momentum: full at the victim's collision edge,
// down to (1 - DamageFalloff) at DamageRadius. DriverRadiusDamage gets the amount without
// that falloff (but with the 10x) because it applies its own distance falloff to the driver.
// Afterwards the first power node in range gets a node healer (heal / capture / flip).
// Damage is credited to the shooter's current pawn (see DamageInstigator below).
function HurtRadius( float DamageAmount, float DamageRadius, class<DamageType> DamageType, float Momentum, vector HitLocation )
{
	local Actor Victims;
	local Pawn P, DamageInstigator;
	local Vehicle V;
	local ONSPowerCore Core;
	local ONSPowerNode Node, NodeToHeal;
	local CSLinkNukeNodeHealer NodeHealer;
	local vector Dir;
	local float AppliedDamage, AppliedMomentum, Dist, DamageScale, FalloffPerUnit;
	local bool bNoInstigator, bHurtNode;

	if ( bHurtEntry )
		return;

	bHurtEntry = true;
	FalloffPerUnit = DamageFalloff / DamageRadius;
	// Instigator is the pawn that fired. If the shooter has since entered a vehicle or turret,
	// that pawn has no Controller or PRI; if they died, it is gone or dead. Use their current
	// pawn instead (None while dead), as Pawn.TakeDamage does for delayed damage. Without this,
	// power cores/nodes ignore the blast: they don't implement SetDelayedDamageInstigatorController
	// (the Actor stub is a no-op), so ONSPowerCore.TakeDamage finds no controller and returns.
	DamageInstigator = Instigator;
	if ( (DamageInstigator == None || DamageInstigator.Controller == None) && InstigatorController != None )
		DamageInstigator = InstigatorController.Pawn;
	bNoInstigator = (DamageInstigator == None || DamageInstigator.Controller == None);

	foreach VisibleCollidingActors( class'Actor', Victims, DamageRadius, HitLocation )
	{
		// don't let blast damage affect fluid - VisibleCollidingActors doesn't really work for them - jag
		if ( Victims == self || Victims.Role != ROLE_Authority || FluidSurfaceInfo(Victims) != None )
			continue;
		if ( Victims == LastTouched )
			LastTouched = None;

		AppliedDamage = DamageAmount;
		AppliedMomentum = Momentum;
		P = Pawn(Victims);
		if ( P != None )
		{
			Core = None;
			V = Vehicle(P);
			if ( P == Instigator || P == DamageInstigator || (InstTeam != 255 && P.GetTeamNum() == InstTeam) )
			{
				if ( P.Health > 0 && ((V == None && bHealPlayers) || (V != None && bHealVehicles)) )
					Spawn(class'CSLinkNuke.CSLinkNukePawnHealer', P);
				continue;
			}
			if ( V != None )
			{
				AppliedDamage *= 10.0;
				AppliedMomentum *= 10.0;
			}
		}
		else
		{
			V = None;
			Core = ONSPowerCore(Victims);
			if ( Core != None )
			{
				Node = ONSPowerNode(Core);
				if ( NodeToHeal == None )
					NodeToHeal = Node;
				if ( Core.DefenderTeamIndex == InstTeam )
					continue;
				if ( Node == None )
					AppliedDamage = CoreDamage;
				else if ( Node.CoreStage != 4 )
				{
					AppliedDamage = NodeDamage;
					bHurtNode = true;
				}
			}
			else if ( ONSPowerNodeEnergySphere(Victims) != None )
			{
				if ( NodeToHeal == None )
					NodeToHeal = ONSPowerNodeEnergySphere(Victims).PowerNode;
				continue;
			}
		}

		Dir = Victims.Location - HitLocation;
		Dist = FMax(1, VSize(Dir));
		Dir /= Dist;
		DamageScale = 1.0 - FalloffPerUnit * FMax(0, Dist - Victims.CollisionRadius);
		if ( bNoInstigator )
		{
			if ( Core != None )
				Core.DelayedDamageInstigatorController = InstigatorController;
			else
				Victims.SetDelayedDamageInstigatorController( InstigatorController );
		}
		Victims.TakeDamage
		(
			DamageScale * AppliedDamage,
			DamageInstigator,
			Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * Dir,
			(DamageScale * AppliedMomentum) * Dir,
			DamageType
		);
		// Nothing else clears it, and it would credit later delayed damage to this shooter.
		if ( bNoInstigator && Core != None )
			Core.DelayedDamageInstigatorController = None;
		if ( V != None && V.Health > 0 )
			V.DriverRadiusDamage(AppliedDamage, DamageRadius, InstigatorController, DamageType, AppliedMomentum, HitLocation);
	}

	// Touched actor that the visibility scan missed: same damage rules, no healing
	// (Victims = None marks a friendly to skip).
	Victims = LastTouched;
	LastTouched = None;
	if ( Victims != None && Victims != self && Victims.Role == ROLE_Authority
		&& FluidSurfaceInfo(Victims) == None && ONSPowerNodeEnergySphere(Victims) == None )
	{
		AppliedDamage = DamageAmount;
		AppliedMomentum = Momentum;
		V = None;
		Core = None;
		P = Pawn(Victims);
		if ( P != None )
		{
			if ( P == Instigator || P == DamageInstigator || (InstTeam != 255 && P.GetTeamNum() == InstTeam) )
				Victims = None;
			else
			{
				V = Vehicle(P);
				if ( V != None )
				{
					AppliedDamage *= 10.0;
					AppliedMomentum *= 10.0;
				}
			}
		}
		else
		{
			Core = ONSPowerCore(Victims);
			if ( Core != None )
			{
				if ( Core.DefenderTeamIndex == InstTeam )
					Victims = None;
				else if ( ONSPowerNode(Core) == None )
					AppliedDamage = CoreDamage;
				else if ( Core.CoreStage != 4 )
				{
					AppliedDamage = NodeDamage;
					bHurtNode = true;
				}
			}
		}

		if ( Victims != None )
		{
			Dir = Victims.Location - HitLocation;
			Dist = FMax(1, VSize(Dir));
			Dir /= Dist;
			DamageScale = 1.0 - FalloffPerUnit * FMax(0, Dist - Victims.CollisionRadius);
			if ( bNoInstigator )
			{
				if ( Core != None )
					Core.DelayedDamageInstigatorController = InstigatorController;
				else
					Victims.SetDelayedDamageInstigatorController( InstigatorController );
			}
			Victims.TakeDamage
			(
				DamageScale * AppliedDamage,
				DamageInstigator,
				Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * Dir,
				(DamageScale * AppliedMomentum) * Dir,
				DamageType
			);
			if ( bNoInstigator && Core != None )
				Core.DelayedDamageInstigatorController = None;
			if ( V != None && V.Health > 0 )
				V.DriverRadiusDamage(AppliedDamage, DamageRadius, InstigatorController, DamageType, AppliedMomentum, HitLocation);
		}
	}

	// Node heal / capture / flip. With flipping off, leave alone a node this blast damaged.
	if ( NodeToHeal != None && bHealNodes && (bFlipNodes || !bHurtNode) )
	{
		NodeHealer = Spawn(class'CSLinkNuke.CSLinkNukeNodeHealer', NodeToHeal);
		if ( NodeHealer != None )
			NodeHealer.Start(InstTeam, InstigatorController, DamageInstigator, bFlipNodes);
	}

	bHurtEntry = false;
}

state Dying
{
	simulated function Explode(vector HitLocation, vector HitNormal) {}
	simulated event PostNetReceive() {}
	function TakeDamage( int Damage, Pawn instigatedBy, Vector hitlocation,
						Vector momentum, class<DamageType> damageType) {}

	// Server only (not simulated); Explode already hid and froze the projectile.
	function BeginState()
	{
		local Controller C;
		local PlayerController PC;
		local float Dist, Scale;

		for ( C=Level.ControllerList; C!=None; C=C.NextController )
		{
			PC = PlayerController(C);
			if ( PC != None && PC.ViewTarget != None )
			{
				Dist = VSize(Location - PC.ViewTarget.Location);
				if ( Dist < DamageRadius * 2.0)
				{
					if (Dist < DamageRadius)
						Scale = 1.0;
					else
						Scale = (DamageRadius*2.0 - Dist) / (DamageRadius);

					C.ShakeView(ShakeRotMag*Scale, ShakeRotRate, ShakeRotTime, ShakeOffsetMag*Scale, ShakeOffsetRate, ShakeOffsetTime);
				}
			}
		}
	}

Begin:
    Sleep(0.8);
    //ApplyMomentum(Location, DamageRadius*SuckScale*1.0, SuckAmount);
    //Sleep(0.05);
    //ApplyMomentum(Location, DamageRadius*SuckScale*0.9, SuckAmount);
    //Sleep(0.05);
    //ApplyMomentum(Location, DamageRadius*SuckScale*0.8, SuckAmount);
    //Sleep(0.05);
    //ApplyMomentum(Location, DamageRadius*SuckScale*0.7, SuckAmount);
    //Sleep(0.05);
    //ApplyMomentum(Location, DamageRadius*SuckScale*0.6, SuckAmount);
    //Sleep(0.05);
    //ApplyMomentum(Location, DamageRadius*SuckScale*0.5, SuckAmount);
    //Sleep(0.05);
    //ApplyMomentum(Location, DamageRadius*SuckScale*0.4, SuckAmount);
    //Sleep(0.05);
    //ApplyMomentum(Location, DamageRadius*SuckScale*0.3, SuckAmount);
    Destroy();
}

defaultproperties
{
     ShakeRotMag=(Z=250.000000)
     ShakeRotRate=(Z=2500.000000)
     ShakeRotTime=6.000000
     ShakeOffsetMag=(Z=10.000000)
     ShakeOffsetRate=(Z=200.000000)
     ShakeOffsetTime=10.000000
     SuckAmount=-40000.000000
     SuckScale=1.800000
     Speed=1000.000000
     MaxSpeed=1000.000000
     // Overwritten from MutUseLinkNuke config in BeginPlay; kept equal to its defaults.
     Damage=250.000000
     CoreDamage=6000
     NodeDamage=5000
     DamageFalloff=0.300000
     DamageRadius=1750.000000
     //MomentumTransfer=200000.000000
     MomentumTransfer=1000000.000000
     MyDamageType=Class'CSLinkNuke.CSLinkNukeDamTypeLinkNuke'
     InstTeam=255
     MaxEffectDistance=14000.000000
     LightType=LT_Steady
     LightEffect=LE_QuadraticNonIncidence
     LightHue=28
     LightBrightness=255.000000
     LightRadius=6.000000
     DrawType=DT_StaticMesh
     StaticMesh=StaticMesh'CSLinkNuke.RedeemerMissile'
     CullDistance=8000.000000
     bDynamicLight=True
     bNetTemporary=False
     bNetNotify=True
     AmbientSound=Sound'WeaponSounds.Misc.redeemer_flight'
     LifeSpan=20.000000
     DrawScale=0.500000
     AmbientGlow=96
     bUnlit=False
     FluidSurfaceShootStrengthMod=10.000000
     SoundVolume=255
     SoundRadius=100.000000
     TransientSoundVolume=1.000000
     TransientSoundRadius=5000.000000
     CollisionRadius=24.000000
     CollisionHeight=12.000000
     bProjTarget=True
     bFixedRotationDir=True
     RotationRate=(Roll=50000)
     DesiredRotation=(Roll=30000)
     ForceType=FT_DragAlong
     ForceRadius=100.000000
     ForceScale=5.000000
	 bUseCylinderCollision=False
}
