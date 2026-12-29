// ============================================================================
// Link Goliath shell
// The splash damages enemies and heals friendly vehicles, players and nodes.
// Damage and healing scale with the linkers the tank had when it fired.
// The teammate closest to the impact is also linked by the tank for a few seconds.
// ============================================================================
class LinkGoliathShell extends ONSRocketProjectile;

var() float LinkMultiplier;			// Extra damage and healing per linker
var() float LinkMultiplierCap;		// Highest total multiplier
var() float PlayerHealMult;			// Share of the healing that players on foot get
var() float SelfDamageMult;			// Share of the unlinked damage our own tank takes from its splash, 0 = only the push
var() float LinkRadius;				// The closest teammate gets linked if it's this close to the impact. At most DamageRadius.
var() Sound LinkSound;				// Played when the shell heals or links something
var() float LinkSoundVolume;		// 2.0 is the loudest
var() float LinkDuration;			// Seconds the link lasts. The tank fires every 2.5 s, the rest covers the next shell's flight.

var int Links;						// Linkers when fired, sets the colors on clients

// Server only
var byte InstTeam;
var float HealAmount;
var DestroyableObjective HealNode;	// A node's base and energy sphere can both be in the blast, so it's healed once at the end
var float HealNodeScale;
var Pawn LinkTarget;				// Closest teammate found so far, linked at the end
var float LinkTargetDist;
var Actor SoundTarget;				// What LinkSound plays on: something we healed, or who we linked

replication
{
	reliable if (bNetInitial && Role == ROLE_Authority)
		Links;
}

// Runs before the spawn-time touch check, so a point-blank shell is set up when it explodes
event BeginPlay()
{
	Super.BeginPlay();

	if (Instigator == None)
		return;

	InstTeam = Instigator.GetTeamNum();
	InstigatorController = Instigator.Controller;
	if (LinkTank3(Instigator) != None)
		Links = LinkTank3(Instigator).Links;

	Damage *= FMin(1.0 + LinkMultiplier * Links, LinkMultiplierCap);

	// TakeDamage applies these to damage, HealDamage doesn't
	HealAmount = Damage * Instigator.DamageScaling;
	if (Instigator.HasUDamage())
		HealAmount *= 2.0;
}

// ONSRocketProjectile without its trail and orange corona
simulated function PostBeginPlay()
{
	Dir = vector(Rotation);
	Velocity = Speed * Dir;
	if (PhysicsVolume.bWaterVolume)
	{
		bHitWater = true;
		Velocity *= 0.6;
	}
	if (Level.bDropDetail)
	{
		bDynamicLight = false;
		LightType = LT_None;
	}

	Super(Projectile).PostBeginPlay();
}

// Links has replicated by now
simulated function PostNetBeginPlay()
{
	Super.PostNetBeginPlay();

	if (Level.NetMode != NM_DedicatedServer)
	{
		SmokeTrailEffect = Spawn(class'LinkGoliathShellTrail', self);
		if (SmokeTrailEffect != None)
			LinkGoliathShellTrail(SmokeTrailEffect).SetLinks(Links);
	}
}

simulated function Explode(vector HitLocation, vector HitNormal)
{
	local LinkGoliathShellExplosion Explosion;

	PlaySound(Sound'WeaponSounds.BExplosion3',, 5.5 * TransientSoundVolume);
	if (EffectIsRelevant(Location, false))
	{
		Explosion = Spawn(class'LinkGoliathShellExplosion',,, HitLocation + HitNormal * 16, rotator(HitNormal) + rot(-16384,0,0));
		if (Explosion != None)
			Explosion.SetLinks(Links);
		if (ExplosionDecal != None && Level.NetMode != NM_DedicatedServer)
			Spawn(ExplosionDecal, self,, Location, rotator(-HitNormal));
	}

	BlowUp(HitLocation);
	Destroy();
}

// ============================================================================
// HealFriendly
// Heals A if it's on our team. Returns true for every teammate, healed or not,
// because they never take the damage. Our own tank doesn't count.
// ============================================================================
function bool HealFriendly(Actor A, float Scale)
{
	local Vehicle V;
	local Pawn P;
	local DestroyableObjective Node;
	local int OldHealth;

	// No teams, no healing
	if (InstTeam == 255 || A == Instigator)
		return false;

	P = Pawn(A);
	if (P != None)
	{
		if (P.GetTeamNum() != InstTeam)
			return false;

		V = Vehicle(P);
		if (V == None)
		{
			if (P.Health > 0 && P.GiveHealth(HealAmount * PlayerHealMult * Scale, P.HealthMax))
				SoundTarget = P;
		}
		else if (InstigatorController != None)
		{
			OldHealth = V.Health;
			// Score like the other link vehicles, but only for health actually restored
			if (V.HealDamage(HealAmount * Scale, InstigatorController, MyDamageType))
			{
				SoundTarget = V;
				if (!V.IsVehicleEmpty() && ONSPlayerReplicationInfo(InstigatorController.PlayerReplicationInfo) != None)
					ONSPlayerReplicationInfo(InstigatorController.PlayerReplicationInfo).AddHealBonus(
						float(V.Health - OldHealth) / Max(class'LinkTank3Gun'.default.VehicleHealScore, 1));
			}
		}
		return true;
	}

	// A power node's energy sphere is owned by its node
	Node = DestroyableObjective(A);
	if (Node == None)
		Node = DestroyableObjective(A.Owner);
	if (Node == None || Node.DefenderTeamIndex != InstTeam)
		return false;

	if (Node == HealNode)
		HealNodeScale = FMax(HealNodeScale, Scale);
	else
	{
		HealPendingNode();
		HealNode = Node;
		HealNodeScale = Scale;
	}
	return true;
}

function HealPendingNode()
{
	if (HealNode != None)
	{
		if (InstigatorController != None && HealNode.HealDamage(HealAmount * HealNodeScale, InstigatorController, MyDamageType))
			SoundTarget = HealNode;
		HealNode = None;
	}
}

// Remembers A if it's the closest teammate so far that a link does something for:
// a vehicle in use, or a player with a link gun in hand. A direct hit always wins.
function CheckLinkTarget(Actor A, bool bDirectHit, vector BlastLocation)
{
	local Pawn P;
	local float Dist;

	P = Pawn(A);
	if (ONSWeaponPawn(P) != None && ONSWeaponPawn(P).VehicleBase != None)
		P = ONSWeaponPawn(P).VehicleBase;
	if (P == None || P == Instigator || P.Health <= 0 || InstTeam == 255 || P.GetTeamNum() != InstTeam)
		return;

	if (bDirectHit)
		Dist = -1000000;
	else
		Dist = VSize(P.Location - BlastLocation) - P.CollisionRadius;
	if (Dist > LinkRadius || (LinkTarget != None && Dist >= LinkTargetDist))
		return;

	if (Vehicle(P) != None)
	{
		if (Vehicle(P).IsVehicleEmpty())
			return;
	}
	else if (LinkGun(P.Weapon) == None)
		return;

	LinkTarget = P;
	LinkTargetDist = Dist;
}

// Makes our tank a linker of LinkTarget for LinkDuration seconds. The tank has a single
// link, like a beam: another shell renews it or moves it to a new target.
function StartLink()
{
	local LinkGoliathShellLink Link, L;

	if (LinkTarget == None || Instigator == None || InstigatorController == None)
		return;

	foreach DynamicActors(class'LinkGoliathShellLink', L)
	{
		if (L.Owner == Instigator)
		{
			Link = L;
			break;
		}
	}
	if (Link == None)
		Link = Spawn(class'LinkGoliathShellLink', Instigator);
	if (Link != None)
	{
		Link.LinkTo(LinkTarget, InstigatorController, LinkDuration);
		if (!Link.bDeleteMe)
			SoundTarget = LinkTarget;
	}
	LinkTarget = None;
}

// One sound per shell, however many teammates it reached. It plays on the target like the link
// gun's, and the tank's driver gets their own because the target is usually too far away to hear.
function PlayLinkSound()
{
	if (SoundTarget == None)
		return;

	SoundTarget.PlaySound(LinkSound, SLOT_None, LinkSoundVolume);
	if (PlayerController(InstigatorController) != None)
		PlayerController(InstigatorController).ClientPlaySound(LinkSound, true, LinkSoundVolume, SLOT_None);
	SoundTarget = None;
}

// Damages enemies like the stock shell. Our own tank takes SelfDamageMult of the unlinked damage.
function HurtEnemy(Actor A, float Scale, vector HitLocation, vector Push, vector BlastLocation)
{
	local float BaseDamage;

	if (A == Instigator)
	{
		// Not even a 0 damage hit: TakeDamage destroys a flipped vehicle whatever the amount
		if (SelfDamageMult <= 0)
		{
			PushSelf(HitLocation, Push);
			return;
		}
		BaseDamage = default.Damage * SelfDamageMult;
	}
	else
		BaseDamage = Damage;

	if (Instigator == None || Instigator.Controller == None)
		A.SetDelayedDamageInstigatorController(InstigatorController);
	A.TakeDamage(Scale * BaseDamage, Instigator, HitLocation, Push, MyDamageType);
	if (Vehicle(A) != None && Vehicle(A).Health > 0)
		Vehicle(A).DriverRadiusDamage(BaseDamage, DamageRadius, InstigatorController, MyDamageType, MomentumTransfer, BlastLocation);
}

// The push our tank would get from TakeDamage, without the damage
function PushSelf(vector HitLocation, vector Push)
{
	if (Vehicle(Instigator) == None || Instigator.Physics != PHYS_Karma)
		return;

	Push *= MyDamageType.default.VehicleMomentumScaling * Vehicle(Instigator).MomentumMult;
	if (Instigator.Location.Z > Level.StallZ)
		Push.Z = FMin(Push.Z, 0);
	Instigator.KAddImpulse(Push, HitLocation);
}

function SplashActor(Actor A, float MinScale, vector BlastLocation)
{
	local vector ToActor;
	local float Dist, Scale;

	ToActor = A.Location - BlastLocation;
	Dist = FMax(1, VSize(ToActor));
	Scale = FMax(MinScale, 1 - FMax(0, (Dist - A.CollisionRadius) / DamageRadius));
	if (!HealFriendly(A, Scale))
	{
		ToActor /= Dist;
		HurtEnemy(A, Scale, A.Location - 0.5 * (A.CollisionHeight + A.CollisionRadius) * ToActor, Scale * MomentumTransfer * ToActor, BlastLocation);
	}
}

// Only the server gets here, BlowUp isn't simulated
simulated function HurtRadius(float DamageAmount, float BlastRadius, class<DamageType> DamageType, float Momentum, vector HitLocation)
{
	local Actor A;

	if (bHurtEntry)
		return;

	bHurtEntry = true;
	foreach VisibleCollidingActors(class'Actor', A, BlastRadius, HitLocation)
	{
		if (A != self && A != HurtWall && A.Role == ROLE_Authority && FluidSurfaceInfo(A) == None)
		{
			CheckLinkTarget(A, A == LastTouched, HitLocation);
			if (A == LastTouched)
				LastTouched = None;
			SplashActor(A, 0, HitLocation);
		}
	}

	// Whatever we ran into gets hit even if the blast can't see it
	if (LastTouched != None && LastTouched != self && LastTouched.Role == ROLE_Authority && FluidSurfaceInfo(LastTouched) == None)
	{
		A = LastTouched;
		LastTouched = None;
		CheckLinkTarget(A, true, HitLocation);
		SplashActor(A, A.CollisionRadius / FMax(1, A.CollisionRadius + A.CollisionHeight), HitLocation);
	}

	HealPendingNode();
	StartLink();
	PlayLinkSound();
	bHurtEntry = false;
}

// Direct vehicle hits come through here, not Touch. Doesn't call Super: a singular
// function can't enter its singular parent, the call would just be skipped.
simulated singular function HitWall(vector HitNormal, Actor Wall)
{
	if (Role == ROLE_Authority)
	{
		if (!Wall.bStatic && !Wall.bWorldGeometry)
		{
			if (!HealFriendly(Wall, 1.0))
				HurtEnemy(Wall, 1.0, Location, MomentumTransfer * Normal(Velocity), Location);
			CheckLinkTarget(Wall, true, Location);
			HurtWall = Wall;
		}
		MakeNoise(1.0);
	}

	Explode(Location + ExploWallOut * HitNormal, HitNormal);
	HurtWall = None;
}

// ============================================================================

defaultproperties
{
     LinkMultiplier=0.450000
     LinkMultiplierCap=3.000000
     PlayerHealMult=0.350000
     SelfDamageMult=0.000000
     LinkRadius=400.000000
     LinkDuration=3.000000
     LinkSound=Sound'WeaponSounds.LinkGun.LinkActivated'
     LinkSoundVolume=0.500000
     InstTeam=255
     MyDamageType=Class'LinkVehiclesOmni.DamTypeLinkGoliathShell'
}
