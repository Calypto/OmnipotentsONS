//=============================================================================
// baSentinelController - Controls Sentinels.
// http://come.to/MrEvil
//=============================================================================
class baSentinelController extends AIController;

var baSentinel Cannon;

var() float TargetWaitTime;
var() int MaxFireFails;
var int FailedFireCounter;

var bool bEnemyIsVisible;
var vector PredictedTargetLocation;
var rotator Aim;

var bool bForceTarget; //Set to true to force the Sentinel to target an actor that is not its enemy.

function DisplayDebug(Canvas Canvas, out float YL, out float YPos)
{
	Focus = Enemy;

	Super.DisplayDebug(Canvas,YL, YPos);

	Canvas.SetDrawColor(255,255,255);

	Canvas.DrawText("Aim.Yaw:"@normalize(Aim).Yaw@"Aim.Pitch:"@normalize(Aim).Pitch);
	YPos += YL;
	Canvas.SetPos(4,YPos);
}

function InitPlayerReplicationInfo(){}

function Possess(Pawn aPawn)
{
	local PlayerReplicationInfo OwnerPRI;

	//Only ever control a Sentinel. Anything else (e.g. a default pawn spawned by GameInfo.RestartPlayer) is rejected.
	Cannon = baSentinel(aPawn);

	if(Cannon == None || Cannon.InstigatorController == None || Cannon.InstigatorController.PlayerReplicationInfo == None)
	{
		if(aPawn != None)
			aPawn.Destroy();

		Destroy();
		return;
	}

	Super.Possess(aPawn);

	OwnerPRI = Cannon.InstigatorController.PlayerReplicationInfo;

	//Never spawn a second PRI; the old one would be orphaned (leaked channel + phantom scoreboard entry).
	if(PlayerReplicationInfo == None)
	{
		PlayerReplicationInfo = Spawn(Class'baSentinelPlayerReplicationInfo', Self,,vect(0,0,0),rot(0,0,0));
		PlayerReplicationInfo.bWelcomed = true; //Possibly fixes multiple entry messages?
	}

	if(OwnerPRI.Team != None)
		PlayerReplicationInfo.Team = OwnerPRI.Team;

	PlayerReplicationInfo.SetPlayerName(OwnerPRI.PlayerName$"'s baSentinel");
	Cannon.PlayerReplicationInfo = PlayerReplicationInfo;
}

//Default RoundEnded state unpossesses the pawn and keeps bIsPlayer controllers alive, orphaning this controller and its PRI.
function RoundHasEnded()
{
	if(Pawn != None)
		Pawn.Destroy(); //Pawn.Destroyed -> PawnDied -> Destroy (controller + PRI).

	Destroy();
}

//Stop shooting, but stay paired with the pawn (default GameEnded state would unpossess it).
function GameHasEnded()
{
	SetTimer(0.0, false);
	Enemy = None;
	GotoState('');
}

simulated function String GetHumanReadableName()
{
	if(PlayerReplicationInfo != None)
		return PlayerReplicationInfo.PlayerName;

	return "baSentinel";
}

function rotator GetViewRotation()
{
	return Cannon.CurrentAim;
}

function PawnDied(Pawn P)
{
	Destroy();
}

function ChangedWeapon(){}

simulated event Destroyed()
{
	if(Role < ROLE_Authority)
		return;

	if(PlayerReplicationInfo != None)
	{
		//Make sure the game is ended if a Sentinel is the last thing killed in Invasion/LMS.
		PlayerReplicationInfo.bOutOfLives = true;

		if(DeathMatch(Level.Game) != None)
			DeathMatch(Level.Game).CheckMaxLives(PlayerReplicationInfo);

		PlayerReplicationInfo.Destroy();
		PlayerReplicationInfo = None;
	}

	//Deliberately not calling Super (Controller.Destroyed): with bIsPlayer it would run GameInfo.Logout
	//("left the game" broadcast, stats, mutator NotifyLogout) and TeamInfo.RemoveFromTeam (Size-- for a
	//controller that was never added to the team).
	RemoveController();
}

//Decide whether the detected pawn can be shot at or not.
function bool PossiblyTarget(Pawn PotentialTarget)
{
	if(PotentialTarget == None || PotentialTarget.Health <= 0 || PotentialTarget.Controller == None)
		return false;

	if(PotentialTarget == Cannon || PotentialTarget.Controller == Cannon.InstigatorController)
		return false;

	if(PotentialTarget.IsA('baSentinel') && baSentinel(PotentialTarget).InstigatorController == Cannon.InstigatorController)
		return false;

	if(SameTeamAs(PotentialTarget.Controller))
		return false;

	//Invisible pawns may be able to sneak past.
	if(PotentialTarget.Visibility < 128 && FRand() < 0.1)
		return false;

	if(PotentialTarget == Enemy)
		return true;

	if(Enemy != None && Enemy.Health > 0 && (bEnemyIsVisible || Level.TimeSeconds - LastSeenTime < 1))
		return false;

	return true;
}

function SetEnemyInfo(bool bCanSee, optional bool bInitial)
{
	Cannon.NewTarget(Enemy);

	if(bCanSee || bInitial)
	{
		LastSeenTime = Level.TimeSeconds;
		LastSeenPos = Enemy.Location;
	}

	bEnemyIsVisible = bCanSee;
	bForceTarget = false;
}

//Waiting for something to shoot at.
state Waiting
{
	function BeginState()
	{
		Enemy = None;
		SetTimer(0.0, false);
		Cannon.SetWaiting();
		Cannon.PlaySound(Cannon.ActivateSound);
	}

	event HearNoise(float Loudness, Actor NoiseMaker)
	{
		local Pawn P;

		//NoiseMaker may already be destroyed, e.g. a projectile making noise as it explodes.
		P = Pawn(NoiseMaker);

		if(P != None && FRand() < Loudness + Cannon.HearingAdjustment && PossiblyTarget(P))
		{
			Enemy = P;
			SetEnemyInfo(false, true);
			GotoState('Tracking');
		}
	}

	event SeePlayer(Pawn Seen)
	{
		if(PossiblyTarget(Seen))
		{
			Enemy = Seen;
			SetEnemyInfo(true);
			GotoState('Tracking');
		}
	}

	event SeeMonster(Pawn Seen)
	{
		if(PossiblyTarget(Seen))
		{
			Enemy = Seen;
			SetEnemyInfo(true);
			GotoState('Tracking');
		}
	}

	//Automatically attack enemy pawns who cause damage.
	function NotifyTakeHit(pawn InstigatedBy, vector HitLocation, int Damage, class<DamageType> DamageType, vector Momentum)
	{
		if(InstigatedBy != None && DamageType != class'baDamTypeSentinel')
		{
			if(PossiblyTarget(InstigatedBy))
			{
				Enemy = InstigatedBy;
				SetEnemyInfo(false, true);
				GotoState('Tracking');
			}
		}
	}
}

//Trying to shoot a target.
state Tracking
{
	function BeginState()
	{
		Cannon.PlaySound(Cannon.AquiredSound);
		SetTimer(Cannon.SWeapon.FireRate, true);
	}

	function ChangedWeapon()
	{
		SetTimer(Cannon.SWeapon.FireRate, true);
	}

	//Check for a better target.
	event SeePlayer(Pawn Seen)
	{
		if(bForceTarget)
			return;
		else if(PossiblyTarget(Seen))
		{
			Enemy = Seen;
			SetEnemyInfo(true);
		}
		else if(Seen == Enemy)
			SetEnemyInfo(true);
	}

	//Check for a better target.
	event SeeMonster(Pawn Seen)
	{
		if(bForceTarget)
			return;
		else if(PossiblyTarget(Seen))
		{
			Enemy = Seen;
			SetEnemyInfo(true);
		}
		else if(Seen == Enemy)
			SetEnemyInfo(true);
	}

	//Keep targeting hidden players for a while, unless a better target comes in to view.
	event EnemyNotVisible()
	{
		if(Level.TimeSeconds - LastSeenTime > TargetWaitTime)
			GotoState('Waiting');
		else
			SetEnemyInfo(false);
	}

	//Target inflicter of damage if possible.
	function NotifyTakeHit(pawn InstigatedBy, vector HitLocation, int Damage, class<DamageType> damageType, vector Momentum)
	{
		if(InstigatedBy != None && !InstigatedBy.IsA('baSentinel'))
		{
			if(PossiblyTarget(InstigatedBy))
			{
				Enemy = InstigatedBy;
				SetEnemyInfo(false);
				GotoState('Tracking');
			}
		}
	}

	function Timer()
	{
		if(bEnemyIsVisible && !bForceTarget)
		{
			if(PossiblyTarget(Enemy))
			{
				if(Cannon.FireAt(PredictedTargetLocation))
					FailedFireCounter = 0;
				else
					FailedFireCounter++;
			}
			else
				GotoState('Waiting');
		}

		//Target is avoiding the line of fire too well?
		if(FailedFireCounter > MaxFireFails)
			SetEnemyInfo(false);
	}

	//Aiming.
	function Tick(float dt)
	{
		local float TempPitch;
		local float PredictionTime;
		local vector PredictionVelocity;
		local vector Origin;

		if(Enemy == None)
		{
			GotoState('Waiting');
			return;
		}
		else if(!bForceTarget || Target == None)
			Target = Enemy;

		Origin = Cannon.Location;
		Origin.Z += Cannon.BaseEyeHeight;

		//If enemy is visible, predict where to shoot, otherwise simply point at where they were last seen.
		//TODO: Sentinel should be aware of projectile's acceleration (and maxspeed) for prediction.
		//TODO: Take into account target's acceleration.
		//TODO: Iterative prediction (use PredictedTargetLocation to calculate PredictionTime).
		//TODO: Guess where falling targets will land and shoot there (trace along predicted path).
		//TODO: Buy faster CPU to do all this stuff.
		if(bEnemyIsVisible)
		{
			//How long it will take for projectile to reach target.
			if(Cannon.SWeapon.ProjectileClass != None)
			{
				PredictionTime = VSize(Target.Location - Origin) / Cannon.SWeapon.ProjectileClass.Default.Speed;

				//Where the target will probably be by then.
				if(VSize(Enemy.Velocity) > 500)
					PredictionVelocity = normal(Target.Velocity) * 500;
				else
					PredictionVelocity = Target.Velocity;

				PredictedTargetLocation = Target.Location + (PredictionVelocity * PredictionTime * Cannon.AimAhead);
			}
			else
				PredictedTargetLocation = Target.Location;
		}
		else
			PredictedTargetLocation = LastSeenPos;

		Aim = rotator(PredictedTargetLocation - Origin);

		TempPitch = Acos(normal(PredictedTargetLocation - Origin) dot vect(0, 0, -1));
		TempPitch *= 32768 / 3.14159265359;
		TempPitch -= 16384;
		Aim.Pitch = TempPitch;

		Aim = normalize(Aim);
		Cannon.DesiredPitch = Aim.Pitch;
		Cannon.DesiredYaw = Aim.Yaw;
	}
}

defaultproperties
{
     TargetWaitTime=5.000000
     MaxFireFails=3
     FovAngle=270.000000
     bIsPlayer=True
     bCanOpenDoors=False
     bCanDoSpecial=False
     bAdrenalineEnabled=False
     PlayerReplicationInfoClass=None
     PawnClass=Class'SENTINELSTEROIDS.baSentinel'
}
