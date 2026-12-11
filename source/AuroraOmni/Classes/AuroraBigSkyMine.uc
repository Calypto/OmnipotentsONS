class AuroraBigSkyMine extends ShockProjectile;

var ONSWeapon OwnerGun;
var bool bDoChainReaction;
var bool bExploded;				// SuperExplosion already ran: never explode twice
var bool bPendingDetonation;	// set off by another mine's blast, waiting for the stagger timer
var float MaxChainReactionDist, ChainReactionDelay;
var float ComboStaggerTime;		// delay for a mine set off at the edge of a blast; closer mines go sooner
var float ChainBonusPerNeighbour;	// extra ComboDamage per mine nearby when set off by another mine
var float ChainDamageScale;		// set when set off by another mine; 1 for the mine hit by the laser
var float DetonationQueuedTime;
var class<ShockBeamEffect> BeamEffectClass;
var class<Emitter> ProjectileEffectClass;
var Emitter ProjectileEffect;

simulated function PostBeginPlay()
{
	Super(Projectile).PostBeginPlay();

	if ( Level.NetMode != NM_DedicatedServer )
	{
		ProjectileEffect = spawn(ProjectileEffectClass, self,, Location, Rotation);
    		ProjectileEffect.SetBase(self);
	}

	Velocity = Speed * Vector(Rotation);
}

simulated function PostNetBeginPlay()
{
	Super.PostNetBeginPlay();

	OwnerGun = ONSWeapon(Owner);
	if (OwnerGun != None)
		OwnerGun.Projectiles[OwnerGun.Projectiles.length] = self;
}

simulated function DestroyTrails()
{
	if (ProjectileEffect != None)
		ProjectileEffect.Destroy();
}

simulated function Destroyed()
{
	if (ProjectileEffect != None)
		ProjectileEffect.Destroy();

	Super.Destroyed();
}

function TakeDamage(int Damage, Pawn EventInstigator, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	if (bExploded)
		return;

	if (DamageType == class'AuroraLaser')
	{
		ComboDamageType = DamageType;
		bDoChainReaction = false;
		Super.TakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType);
	}
	else if (DamageType == ComboDamageType)
	{
		// Set off by another mine's blast. Going off right here would run every mine's blast in one tick.
		// Wait instead, longer the farther away the blast was. HurtRadius scales Momentum by distance;
		// Momentum, not Damage, because chained blasts scale up Damage but never Momentum.
		if (!bPendingDetonation)
		{
			bPendingDetonation = true;
			// Stop where it was set off, like the old instant chain did. No collision while waiting:
			// later blasts skip it, and nothing can touch it and pop it early.
			SetPhysics(PHYS_None);
			SetCollision(false);
			SetChainDamageScale();
			if (EventInstigator != None)
				Instigator = EventInstigator;
			DetonationQueuedTime = Level.TimeSeconds;
			SetTimer(FMax(0.01, ComboStaggerTime * (1.0 - VSize(Momentum) / ComboMomentumTransfer)), false);
		}
	}
}

// The old chain re-blasted a mine once per nearby mine that re-hit it: about 1 + 0.54 * neighbours blasts each.
// One blast with that much damage gives the same total. Counted when set off, while the chain's mines are all still here.
function SetChainDamageScale()
{
	local int x, Neighbours;
	local Projectile P;

	if (OwnerGun == None)
		return;
	for (x = 0; x < OwnerGun.Projectiles.Length; x++)
	{
		P = OwnerGun.Projectiles[x];
		if (P != None && P != self && VSize(P.Location - Location) <= ComboRadius + P.CollisionRadius)
			Neighbours++;
	}
	ChainDamageScale = 1.0 + ChainBonusPerNeighbour * Neighbours;
}

function SuperExplosion()
{
	local actor HitActor;
	local vector HitLocation, HitNormal;
	local Emitter E;

	if (bExploded)
		return;
	bExploded = true;
	bPendingDetonation = false;
	// Before the blast, so blasts that follow don't list or trace this mine
	SetCollision(false);

	HurtRadius(ComboDamage * ChainDamageScale, ComboRadius, class'AuroraCombo', ComboMomentumTransfer, Location);

	E = Spawn(class'AuroraComboEffect');
	if ( Level.NetMode == NM_DedicatedServer )
	{
		if ( E != None )
			E.LifeSpan = 0.25;
	}
	else if ( EffectIsRelevant(Location,false) )
	{
		HitActor = Trace(HitLocation, HitNormal,Location - Vect(0,0,120), Location,false);
		if ( HitActor != None )
			Spawn(class'ComboDecal',self,,HitLocation, rotator(vect(0,0,-1)));
	}
	//PlaySound(ComboSound, SLOT_None,1.0,,800);
	PlaySound(ComboSound, SLOT_None,0.5,,800,,true);
	DestroyTrails();

	if (bDoChainReaction)
	{
		SetPhysics(PHYS_None);
		bHidden = true;
		SetTimer(ChainReactionDelay, false);
	}
	else
		Destroy();
}

State WaitForCombo
{
	function Tick(float DeltaTime)
	{
		if (ComboTarget == None || ComboTarget.bDeleteMe || ONSWeaponPawn(Instigator) == None || ONSWeaponPawn(Instigator).Gun == None)
		{
			GotoState('');
			return;
		}

		if ( (Velocity Dot (ComboTarget.Location - Location)) <= 0 )
		{
			if ( VSize(ComboTarget.Location - Location) <= ComboRadius + ComboTarget.CollisionRadius )
			{
				ONSWeaponPawn(Instigator).Gun.DoCombo();
			}
			GotoState('');
			return;
		}
		else if ( (VSize(ComboTarget.Location - Location) <= 0.5 * ComboRadius + ComboTarget.CollisionRadius) )
		{
			ONSWeaponPawn(Instigator).Gun.DoCombo();
			GotoState('');
			return;
		}
	}
}

function Timer()
{
	local int x;
	local ShockBeamEffect Beam;
	local AuroraBigSkyMine M, ChainTarget;
	local float Dist, BestDist;

	if (bPendingDetonation)
	{
		// A timer set earlier this tick fires this same tick if it's shorter than DeltaTime; push it to the next tick
		if (Level.TimeSeconds == DetonationQueuedTime)
			SetTimer(0.01, false);
		else
			SuperExplosion();
		return;
	}

	if (OwnerGun != None)
	{
		BestDist = MaxChainReactionDist;
		for (x = 0; x < OwnerGun.Projectiles.length; x++)
		{
			// Destroyed actors aren't None until the engine's next reference cleanup, so check bDeleteMe too.
			// Mines that already went off stay listed until destroyed: SetChainDamageScale counts them.
			M = AuroraBigSkyMine(OwnerGun.Projectiles[x]);
			if (M == None || M == self || M.bDeleteMe)
			{
				OwnerGun.Projectiles.Remove(x, 1);
				x--;
			}
			else if (!M.bExploded && !M.bPendingDetonation)
			{
				Dist = VSize(Location - M.Location);
				if (Dist < BestDist)
				{
					ChainTarget = M;
					BestDist = Dist;
				}
			}
		}

		if (ChainTarget != None)
		{
			Beam = Spawn(BeamEffectClass,,, Location, rotator(ChainTarget.Location - Location));
			if (Beam != None)
			{
				Beam.Instigator = None;
				Beam.AimAt(ChainTarget.Location, Normal(ChainTarget.Location - Location));
			}
			// Straight to SuperExplosion: the beam already is the delay, so skip TakeDamage's stagger
			if (Instigator != None)
				ChainTarget.Instigator = Instigator;
			ChainTarget.SetChainDamageScale();
			ChainTarget.SuperExplosion();
		}
	}

	Destroy();
}

defaultproperties
{
     bDoChainReaction=True
     MaxChainReactionDist=8000.000000
     ChainReactionDelay=0.150000
     ComboStaggerTime=0.100000
     ChainBonusPerNeighbour=0.540000
     ChainDamageScale=1.000000
     BeamEffectClass=Class'XWeapons.ShockBeamEffect'
     ProjectileEffectClass=Class'AuroraOmni.AuroraSkyMineEffect'
     ComboDamage=150.000000
     ComboRadius=1100.000000
     ComboDamageType=Class'AuroraOmni.AuroraCombo'
     Speed=2600.000000
     MaxSpeed=2600.000000
     Damage=40.000000
     MomentumTransfer=150000.000000
     MyDamageType=Class'AuroraOmni.AuroraSkyMineKill'
     DrawType=DT_None
     LifeSpan=4.650000
     DrawScale=3.10000
     Style=STY_Additive
     CollisionRadius=20.000000
     CollisionHeight=20.000000
     bSelected=True
}
