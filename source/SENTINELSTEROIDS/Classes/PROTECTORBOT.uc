//=============================================================================
// Krall.
//=============================================================================
class PROTECTORBOT extends bamymonster;

// Original: #EXEC obj load file=../Animations/Protector.ukx package=SENTINELSTEROIDS.u
// Protector.ukx, S.ukx and NTS.usx are lost; their objects (group U) were carried out of the 2013 SENTINELSTEROIDS.u.
#exec OBJ LOAD FILE=../SENTINELSTEROIDS/Resources/SentinelSteroidsRes.u PACKAGE=SENTINELSTEROIDS
#EXEC AUDIO IMPORT FILE="Sounds\prohit.wav" NAME="OW"
#EXEC AUDIO IMPORT FILE="Sounds\proBIGHIT.wav" NAME="Scream"
#EXEC AUDIO IMPORT FILE="Sounds\Bored.wav" NAME="Idle"
#EXEC AUDIO IMPORT FILE="Sounds\DEATH.wav" NAME="DIE"

var() int AmmoCost;
var abaFriendlyMonsterController abaFriendlyMonsterController;
var Controller InstigatorController;
const  TargetRadius= 1200;
var bool bAttackSuccess;
var bool bSuperAggressive;
var name MeleeAttack[5];
var Decoration TeamMarker;

function PostBeginPlay()
{
	Super.PostBeginPlay();
	bSuperAggressive = (FRand() < 0.5);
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
simulated function String GetHumanReadableName()
{
	if(PlayerReplicationInfo != None)
		return PlayerReplicationInfo.PlayerName$"'s PET";

	return "PROTECTORBOT";
}

//Fix for ubiquitous no-instigator bug.
function RenewInstigator()
{
	if(InstigatorController == None)
		Died(None, None, Location);

	if((Instigator == None || Instigator == self) && InstigatorController.Pawn != None)
		Instigator = InstigatorController.Pawn;
}

function RangedAttack(Actor A)
{
	if ( bShotAnim )
		return;
	else if ( Physics == PHYS_Swimming )
		SetAnimAction('Turn');
	else if ( VSize(A.Location - Location) < MeleeRange + CollisionRadius + A.CollisionRadius )
	{
		PlaySound(sound'SCREAM',SLOT_Talk);
		SetAnimAction(MeleeAttack[Rand(5)]);
	}	
	else
	{
		if ( bSuperAggressive && !Controller.bPreparingMove && Controller.InLatentExecution(Controller.LATENT_MOVETOWARD) )
			return;
		if ( Controller.InLatentExecution(501) ) // LATENT_MOVETO
			return;
		SetAnimAction('Fire');
	}
	Controller.bPreparingMove = true;
	Acceleration = vect(0,0,0);
	bShotAnim = true;
}

function StrikeDamageTarget()
{
	if (MeleeDamageTarget(20, 21000 * Normal(Controller.Target.Location - Location)))
		PlaySound(sound'Scream',SLOT_Interact);
}

function vector GetFireStart(vector X, vector Y, vector Z)
{
		return Location + 0.9*X - 0.5*z;;
}

function SpawnShot()
{
	FireProjectile();
}

function PlayTakeHit(vector HitLocation, int Damage, class<DamageType> DamageType)
{
	local rotator r;

		
	if ( (Health > 30) || (Damage < 20) || (HitLocation.Z > Location.Z) )
	{
		Super.PlayTakeHit(HitLocation, Damage, DamageType);
		return;
	}
	r = rotator(Location - HitLocation);
	CreateGib('lthigh',DamageType,r);
	CreateGib('rthigh',DamageType,r);
	
	bWaitForAnim = false;
}

simulated function PlayDying(class<DamageType> DamageType, vector HitLoc)
{
	Super.PlayDying(DamageType,HitLoc);
    
}

function PlayVictory()
{
	Controller.bPreparingMove = true;
	Acceleration = vect(0,0,0);
	bShotAnim = true;
    PlaySound(sound'Idle',SLOT_Interact);	
	SetAnimAction('Twirl');
	Controller.Destination = Location;
	Controller.GotoState('TacticalMove','WaitForAnim');
}

function ThrowDamageTarget()
{
	bAttackSuccess = MeleeDamageTarget(30, vect(0,0,0));
	if ( bAttackSuccess )
		PlaySound(sound'DIE',SLOT_Interact);
}

function ThrowTarget() 
{
	if ( bAttackSuccess && (VSize(Controller.Target.Location - Location) < CollisionRadius + Controller.Target.CollisionRadius + 1.5 * MeleeRange) )
	{
		PlaySound(sound'Idle',SLOT_Interact);
		if (Pawn(Controller.Target) != None)
		{
			Pawn(Controller.Target).AddVelocity( 
				(50000.0 * (Normal(Controller.Target.Location - Location) + vect(0,0,1)))/Controller.Target.Mass);
		}
	}
}

defaultproperties
{
     MeleeAttack(0)="Fire"
     MeleeAttack(1)="Fire"
     MeleeAttack(2)="Fire"
     MeleeAttack(3)="RunF"
     MeleeAttack(4)="RunF"
     bMeleeFighter=False
     HitSound(0)=Sound'SENTINELSTEROIDS.OW'
     HitSound(1)=Sound'SENTINELSTEROIDS.OW'
     HitSound(2)=Sound'SENTINELSTEROIDS.OW'
     HitSound(3)=Sound'SENTINELSTEROIDS.OW'
     DeathSound(0)=Sound'SENTINELSTEROIDS.DIE'
     DeathSound(1)=Sound'SENTINELSTEROIDS.DIE'
     DeathSound(2)=Sound'SENTINELSTEROIDS.DIE'
     DeathSound(3)=Sound'SENTINELSTEROIDS.DIE'
     ChallengeSound(0)=Sound'SENTINELSTEROIDS.Idle'
     ChallengeSound(1)=Sound'SENTINELSTEROIDS.Idle'
     ChallengeSound(2)=Sound'SENTINELSTEROIDS.Idle'
     ChallengeSound(3)=Sound'SENTINELSTEROIDS.Idle'
     FireSound=Sound'ONSVehicleSounds-S.LaserSounds.Laser09'
     AmmunitionClass=Class'SENTINELSTEROIDS.BOTAmmo'
     bCanStrafe=False
     JumpZ=550.000000
     ControllerClass=Class'SENTINELSTEROIDS.abaFriendlyMonsterController'
     MovementAnims(1)="RunF"
     MovementAnims(2)="RunF"
     MovementAnims(3)="RunF"
     SwimAnims(0)="JumpTakeoff"
     SwimAnims(1)="JumpTakeoff"
     SwimAnims(2)="JumpTakeoff"
     SwimAnims(3)="JumpTakeoff"
     WalkAnims(1)="Turn"
     WalkAnims(2)="Turn"
     WalkAnims(3)="Turn"
     IdleSwimAnim="JumpTakeoff"
     Mesh=SkeletalMesh'SENTINELSTEROIDS.U.Bot'
}
