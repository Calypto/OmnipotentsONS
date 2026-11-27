class baBruteok extends bamyMonster;
var sound FootStep[2];
var name DeathAnim[3];
var name HitAnim[2];
var() int AmmoCost;
var baFriendlyMonsterController baFriendlyMonsterController;
var Controller InstigatorController;
const  TargetRadius= 1200;
var bool bLunging;
var Decoration TeamMarker;
var vector Thruster;
var vector TeamMarkerOffset;
var Emitter SmokeTrail;

function Bump(actor Other)
{
	local name Anim;
	local float frame,rate;

	if ( bShotAnim && bLunging )
	{
		bLunging = false;
		GetAnimParams(0, Anim,frame,rate);
		if ( Anim == 'MeleStrike' )
			MeleeDamageTarget(12, (20000.0 * Normal(Controller.Target.Location - Location)));
	}
	Super.Bump(Other);
}

event PostBeginPlay()
{

	if ( Level.NetMode != NM_DedicatedServer)
	{
                Thruster = vect(0,0,2);
		SmokeTrail = Spawn(class'ONSMASRocketTrailEffect',,,Location + Thruster);
		SmokeTrail.Setbase(self);
        }

	Super.PostBeginPlay();
	if(xHealth!=0)
		Health=xHealth;

}

function RangedAttack(Actor A)
{
	local float Dist;

	if ( bShotAnim )
		return;

	Dist = VSize(A.Location - Location);
	if ( Dist > 350 )
		return;
	bShotAnim = true;
	PlaySound(ChallengeSound[Rand(4)], SLOT_Interact);
	if ( Dist < MeleeRange + CollisionRadius + A.CollisionRadius )
	{
  		if ( FRand() < 0.5 )
  			SetAnimAction('MeleStrike');
  		else
  			SetAnimAction('MeleBlow');
		MeleeDamageTarget(8, vect(0,0,0));
		Controller.bPreparingMove = true;
		Acceleration = vect(0,0,0);
		return;
	}

	// lunge at enemy
	bLunging = true;
	Enable('Bump');
	SetAnimAction('MeleBlow');
	Velocity = 500 * Normal(A.Location + A.CollisionHeight * vect(0,0,0.75) - Location);
	if ( dist > CollisionRadius + A.CollisionRadius + 35 )
		Velocity.Z += 0.7 * dist;
	SetPhysics(PHYS_Falling);
}

//Set up instigator and team stuff.
function InitializeFor(Pawn Placer)
{
	if(Placer == None || Placer.Controller == None || Placer.Controller.PlayerReplicationInfo == None || Controller == None)
	{
		Destroy();
		return;
	}

	Instigator = Placer;
	InstigatorController = Placer.Controller;
	Controller.Possess(self);
}

function int AmmoValue()
{
	return (0.5 * AmmoCost * Health / Default.Health);
}

replication
{
	reliable if(Role == ROLE_Authority)
		InstigatorController;

}
simulated function PlayDirectionalHit(Vector HitLoc)
{
	if ( FRand() < 0.6 )
		TweenAnim('Bored', 0.05);
	else if(FRand() < 0.1 )
		TweenAnim('hovering', 0.05);
	else
		TweenAnim('Bored', 0.05);
}
simulated function AnimEnd(int Channel)
{
	local name Anim;
	local float frame,rate;


	if ( Channel == 0 )
	{
		GetAnimParams(0, Anim,frame,rate);
		if ( Anim == 'Idle')
			IdleWeaponAnim = 'Bob';
		else if ( (Anim == 'Bob') && (FRand() < 0.5) )
			IdleWeaponAnim = 'look';
		else if ( (Anim == 'look') && (FRand() < 0.5) )
			IdleWeaponAnim = 'footTap';
		else
			IdleWeaponAnim = 'Idle';
	}
	Super.AnimEnd(Channel);
}

simulated function Step()
{
	PlaySound(FootStep[Rand(2)], SLOT_Interact);
}

simulated function PlayDying(class<DamageType> DamageType, vector HitLoc)
{
	AmbientSound = None;
    bCanTeleport = false;
    bReplicateMovement = false;
    bTearOff = true;
    bPlayedDeath = true;

	HitDamageType = DamageType; // these are replicated to other clients
    TakeHitLocation = HitLoc;
	LifeSpan = RagdollLifeSpan;

    GotoState('Dying');

	Velocity += TearOffMomentum;
    BaseEyeHeight = Default.BaseEyeHeight;
    SetPhysics(PHYS_Falling);

    if ( (DamageType == class'DamTypeSniperHeadShot')
		|| ((HitLoc.Z > Location.Z + 0.75 * CollisionHeight) && (FRand() > 0.5)
			&& (DamageType != class'DamTypeAssaultBullet') && (DamageType != class'DamTypeMinigunBullet') && (DamageType != class'DamTypeFlakChunk')) )
    {
		PlayAnim('Death',1,0.05);
		CreateGib('head',DamageType,Rotation);
		return;
	}
	if ( Velocity.Z > 300 )
	{
		if ( FRand() < 0.5 )
			PlayAnim('Death',1.2,0.05);
		else
			PlayAnim('Death',1.2,0.05);
		return;
	}
	PlayAnim(DeathAnim[Rand(4)],1.2,0.05);
}

simulated function String GetHumanReadableName()
{
	if(PlayerReplicationInfo != None)
		return PlayerReplicationInfo.PlayerName$"'s PET";

	return "babruteok";
}

//Fix for ubiquitous no-instigator bug.
function RenewInstigator()
{
	if(InstigatorController == None)
		Died(None, None, Location);

	if((Instigator == None || Instigator == self) && InstigatorController.Pawn != None)
		Instigator = InstigatorController.Pawn;
}

function Died(Controller Killer, class<DamageType> DamageType, vector HitLocation)
{
	if(Killer != None)
	{
		RenewInstigator();
		HurtRadius(Default.Health * 0.125, (CollisionRadius + CollisionHeight) * 3, class'baDamTypeSentinelExplosion', 10000, Location);
	}

	if(Controller != None)
	{
		Controller.PawnDied(self);
		PlayDying(DamageType, HitLocation);
	}
	else
		Destroy();
}

simulated event Destroyed()
{
        if(xHealth!=0)
	TeamMarker.Destroy();
	Super.Destroyed();
        SmokeTrail.Destroy();
}

defaultproperties
{
     Footstep(0)=Sound'SkaarjPack_rc.Cow.walkC'
     Footstep(1)=Sound'SkaarjPack_rc.Cow.walkC'
     DeathAnim(0)="Death"
     DeathAnim(1)="Death"
     AmmoCost=100
     MonsterName="PET"
     HitSound(0)=Sound'ONSVehicleSounds-S.Hydraulics.Hydraulic02'
     HitSound(1)=Sound'ONSVehicleSounds-S.Hydraulics.Hydraulic01'
     HitSound(2)=Sound'ONSVehicleSounds-S.Hydraulics.Hydraulic02'
     HitSound(3)=Sound'ONSVehicleSounds-S.Hydraulics.Hydraulic01'
     DeathSound(0)=Sound'AssaultSounds.SkaarjShip.SkShipDecel01'
     DeathSound(1)=Sound'AssaultSounds.SkaarjShip.SkShipDecel01'
     DeathSound(2)=Sound'AssaultSounds.SkaarjShip.SkShipDecel01'
     DeathSound(3)=Sound'AssaultSounds.SkaarjShip.SkShipDecel01'
     MeleeRange=120.000000
     ControllerClass=Class'SENTINELSTEROIDS.baFriendlyMonsterController'
     MovementAnims(0)="hovering"
     MovementAnims(1)="hovering"
     MovementAnims(2)="hovering"
     MovementAnims(3)="hovering"
     TurnLeftAnim="hovering"
     TurnRightAnim="hovering"
     WalkAnims(0)="hovering"
     WalkAnims(1)="hovering"
     WalkAnims(2)="hovering"
     WalkAnims(3)="hovering"
     AirAnims(0)="Bored"
     AirAnims(1)="hovering"
     AirAnims(2)="hovering"
     AirAnims(3)="Bored"
     TakeoffAnims(0)="Hyper"
     LandAnims(0)="Bored"
     DoubleJumpAnims(0)="MeleSwing"
     DodgeAnims(0)="Bored"
     AirStillAnim="hovering"
     TakeoffStillAnim="hovering"
     IdleWeaponAnim="Crazy"
     IdleRestAnim="hovering"
     TauntAnims(0)="Death"
     Mesh=SkeletalMesh'SENTINELSTEROIDS.U.GuardianKnight'
     Skins(0)=Texture'EXTREMES.Pickup.bdr01CS-2'
     Skins(1)=Texture'WeaponSkins.AmmoPickups.FlakAmmoTex'
     bCollideWhenPlacing=True
     SoundRadius=150.000000
     CollisionRadius=40.000000
     CollisionHeight=35.000000
     Mass=120.000000
}
