//Monster that is friendly to a player and follows him/her around
class abaFriendlyMonsterController extends bavaptorsSlaveController;

var PROTECTORBOT Pet;
//var HELLMINESkiner Skinner;
var int        teamIndex;
//var float      WanderTime;           //don't wander too long
//var float      MaxWanderTime;
//var float      WanderStartTime;
//var float      MaxAttackWanderDistance;
//var bool       bCanBeMaster;
var bool bTeamGame;
//var bool       bLookForNewMaster;
//var float      TimeSinceSetMaster;

function InitPlayerReplicationInfo(){}

function Possess(Pawn aPawn)
{
	Super.Possess(aPawn);

	if(aPawn == None)
		Destroy();

	pet = PROTECTORBOT(aPawn);

	PlayerReplicationInfo = Spawn(Class'bapetPlayerReplicationInfo', Self,,vect(0,0,0),rot(0,0,0));

	if(pet.InstigatorController.PlayerReplicationInfo.Team != None)
		PlayerReplicationInfo.Team = pet.InstigatorController.PlayerReplicationInfo.Team;

	PlayerReplicationInfo.SetPlayerName(Pet.InstigatorController.PlayerReplicationInfo.PlayerName$"'s Pet");
	PlayerReplicationInfo.bWelcomed = true; //Possibly fixes multiple entry messages?
	pet.PlayerReplicationInfo = PlayerReplicationInfo;
	pet.MaxFallSpeed = 1.1 * pet.default.MaxFallSpeed; // so bots will accept a little falling damage for shorter routes
	Pawn.SetMovementPhysics();
	if (pet.Physics == PHYS_Walking)
		pet.SetPhysics(PHYS_Falling);
	//enable('NotifyBump');
}
 function PossessedBy(Controller C)
{
}
//function WanderOrCamp(bool lookForNewMaster)
//{
//    if (Master == none){
//    bLookForNewMaster = lookforNewMaster;
//    if(!bLookForNewMaster){
//        SetTeam(2);
//    }
   //if( string(getstatename()) == "sleeping")
   //   level.game.broadcast(self,"wandering from sleeping state!!!",'say');
// 	GotoState('preRestFormation');
//  }
//}
//function SetTeam(byte newTeamIndex){
//    //log("setting team to: "$newTeamIndex);
//    TeamIndex = newTeamIndex;
//    if(PlayerReplicationInfo!= none){
//        if(newTeamIndex == 0 || newTeamIndex == 1)
//            PlayerReplicationInfo.Team = level.GRI.Teams[newTeamIndex];
//        else
//            PlayerReplicationInfo.Team = none;
//    }
//}

//function SetMaster(Controller NewMaster)
//{
//        TimeSinceSetMaster = Level.TimeSeconds;
//	Master = NewMaster;
//	if (Master.PlayerReplicationInfo != None && Master.PlayerReplicationInfo.Team != None)
//	{
//		PlayerReplicationInfo = spawn(class'PlayerReplicationInfo', self);
//		PlayerReplicationInfo.PlayerName = Master.PlayerReplicationInfo.PlayerName$"'s"@Pawn.GetHumanReadableName();
//		PlayerReplicationInfo.bIsSpectator = true;
//		PlayerReplicationInfo.Team = Master.PlayerReplicationInfo.Team;
//		PlayerReplicationInfo.RemoteRole = ROLE_None;
//		Pawn.PlayerReplicationInfo = PlayerReplicationInfo;
//		Pawn.bNoTeamBeacon = true;
//		if (PlayerReplicationInfo.Team.TeamIndex < 2)
//		{
//			Skinner = spawn(class'FriendlyMonsterSkinner', Pawn);
//			Skinner.Team = PlayerReplicationInfo.Team.TeamIndex;
//			if (Level.NetMode != NM_DedicatedServer)
//				Skinner.CreateMonsterSkins();
//		}
//	}
//}

function bool FindNewEnemy()
{
	local Pawn BestEnemy;
	local float BestDist;
	local Controller C;

	BestDist = 50000.f;
	for (C = Level.ControllerList; C != None; C = C.NextController)
		if ( C != pet.InstigatorController && C != self && C.Pawn != None && (baFriendlyMonsterController(C) == None || baFriendlyMonsterController(C).pet.InstigatorController != pet.InstigatorController) && !C.SameTeamAs(pet.InstigatorController)
		     && VSize(C.Pawn.Location - Pawn.Location) < BestDist && !Monster(Pawn).SameSpeciesAs(C.Pawn) && CanSee(C.Pawn) )
		{
			BestEnemy = C.Pawn;
			BestDist = VSize(C.Pawn.Location - Pawn.Location);
		}

	if ( BestEnemy == Enemy )
		return false;

	if ( BestEnemy != None )
	{
		ChangeEnemy(BestEnemy, true);
		return true;
	}
	return false;
}

function bool SetEnemy(Pawn NewEnemy, optional bool bThisIsNeverUsed)
{
	local float EnemyDist;

	if (NewEnemy == None || NewEnemy.Health <= 0 || NewEnemy.Controller == None || NewEnemy == Enemy)
		return false;
	if ( pet.InstigatorController != None && ( (pet.InstigatorController.Pawn != None && NewEnemy == pet.InstigatorController.Pawn)
				 || (baFriendlyMonsterController(NewEnemy.Controller) != None && baFriendlyMonsterController(NewEnemy.Controller).pet.InstigatorController == pet.InstigatorController) ) )
		return false;
	if (NewEnemy.Controller.SameTeamAs(pet.InstigatorController) || !CanSee(NewEnemy))
		return false;

	if (Enemy == None)
	{
		ChangeEnemy(NewEnemy, CanSee(NewEnemy));
		return true;
	}

	EnemyDist = VSize(Enemy.Location - Pawn.Location);
	if ( EnemyDist < Pawn.MeleeRange )
		return false;

	if ( EnemyDist > 1.7 * VSize(NewEnemy.Location - Pawn.Location))
	{
		ChangeEnemy(NewEnemy, CanSee(NewEnemy));
		return true;
	}
	return false;
}

function ChangeEnemy(Pawn NewEnemy, bool bCanSeeNewEnemy)
{
	Super.ChangeEnemy(NewEnemy, bCanSeeNewEnemy);

	//hack for invasion monsters so they'll fight back
	if ( MonsterController(NewEnemy.Controller) != None && baFriendlyMonsterController(NewEnemy.Controller) == None
	     && (NewEnemy.Controller.Enemy == pet.InstigatorController.Pawn || FRand() < 0.5) )
		MonsterController(NewEnemy.Controller).ChangeEnemy(Pawn, NewEnemy.Controller.CanSee(Pawn));
}

function HearNoise(float Loudness, Actor NoiseMaker)
{
}

event SeePlayer(Pawn SeenPlayer)
{
	if (Enemy == None && ((ChooseAttackCounter < 2) || (ChooseAttackTime != Level.TimeSeconds)) && SetEnemy(SeenPlayer))
		WhatToDoNext(3);
	if ( Enemy == SeenPlayer )
	{
		VisibleEnemy = Enemy;
		EnemyVisibilityTime = Level.TimeSeconds;
		bEnemyIsVisible = true;
	}
}

//function SetNewMaster(Pawn NewMaster){
// local Vehicle VehicleMaster;
//
//   TimeSinceSetMaster = 0;
//    if(NewMaster==none){
//        PlayerReplicationInfo.SetPlayerName("Lostpet");
//          Master=none;
//         //TeamIndex = 2;  //bogus team index
//        SetTeam(2);
//
//  }
//  else{
//        if(bTeamGame){
//            if(Master != none){
//                 Return;
//
//            }
//            else
//                Master = none;
//         }
//
//        //TeamIndex = NewMaster.Controller.PlayerReplicationInfo.Team.TeamIndex; //TODO: make sure this will never access none
//            SetTeam(NewMaster.PlayerReplicationInfo.Team.TeamIndex);
//
//        PlayerReplicationInfo.SetPlayerName(master.GetHumanReadableName()$"'s healthbot");
//        Enemy =NewMaster;    //to fool the ai into following it
//        }
//  }

function ExecuteWhatToDoNext()
{
	bHasFired = false;
	GoalString = "WhatToDoNext at "$Level.TimeSeconds;
	if ( Pawn == None )
	{
		warn(GetHumanReadableName()$" WhatToDoNext with no pawn");
		return;
	}

	// if we don't have a master, then we should die
	if (pet.InstigatorController == None || pet.InstigatorController.PlayerReplicationInfo == None || pet.InstigatorController.PlayerReplicationInfo.bOnlySpectator)
	{
		//GotoState('RestFormation');
		return;
	}

	if ( bPreparingMove && Monster(Pawn).bShotAnim )
	{
		Pawn.Acceleration = vect(0,0,0);
		GotoState('WaitForAnim');
		return;
	}
	if (Pawn.Physics == PHYS_None)
		Pawn.SetMovementPhysics();
	if ( (Pawn.Physics == PHYS_Falling) && DoWaitForLanding() )
		return;
	if ( (Enemy != None) && ((Enemy.Health <= 0) || (Enemy.Controller == None)) )
		Enemy = None;

	if ( (Enemy == None) || !EnemyVisible() )
		FindNewEnemy();

	if ( Enemy != None )
		ChooseAttackMode();
	else if (Instigator.Controller.Pawn != None)
		FollowMaster();
	else
	{
		GoalString = "WhatToDoNext Wander or Camp at "$Level.TimeSeconds;
		WanderOrCamp(true);
	}
}

//state preRestFormation extends NoGoal
//{
//	ignores EnemyNotVisible , SeePlayer, HearNoise;
//
    //    event tick(float delta){
   //if(enemy != none || master != none)
    //}
//
  //     event bool NotifyBump(Actor Other){
    //   if(Pawn(Other) != none && Pawn(Other).bCanPickupInventory && (Pawn(Other).Health > 0) && Pawn(Other).IsPlayerPawn())
    //      SetNewMaster(Pawn(Other));
    //      enemy=Pawn(other);
     //      Level.Game.Broadcast(self, "I Found you MOMMIE!Moooo!!", 'Say');
      //    gotostate('Charging');
  //        return true;
     //  }
//
//
//	function CancelCampFor(Controller C)
//	{
//		DirectedWander(Normal(Pawn.Location - C.Pawn.Location));
//	}
//
//	function bool Formation()
//	{
//		return true;
//	}
//
//	function Timer()
//	{
//		SetCombatTimer();
//		enable('NotifyBump');
//	}
//
//
//	function PickDestination()
//	{
//		if ( TestDirection(VRand(),Destination) )
//			return;
//		TestDirection(VRand(),Destination);
//	}
//
//
//	function BeginState()
//	{
//
//	   //HealthBot(Pawn).TurnEyes(YELLOW);
//	   WanderStartTime=Level.TimeSeconds;
//	   //Level.Game.Broadcast(self, "healthbot entered RestFormation state", 'Say');
//	   //clear out the team
//	   //bMustAvenge=false;
//	   Enemy = None;
//	   SetNewMaster(none);
//		//Pawn.bCanJump = false;
//		//Pawn.bAvoidLedges = true;
//		//Pawn.bStopAtLedges = true;
//		//Pawn.SetWalking(true);
//		MinHitWall += 0.15;
//	}
//
//	function EndState()
//	{
//	   WanderTime=0;   //reset the wander time
//		MonitoredPawn = None;
//		MinHitWall -= 0.15;
//                if ( Pawn != None )
//		{
//			//Pawn.bStopAtLedges = false;
//			//Pawn.bAvoidLedges = false;
//			//Pawn.SetWalking(false);
//			//if (Pawn.JumpZ > 0)
//			//	Pawn.bCanJump = true;
//		}
//	}
//
//	event MonitoredPawnAlert()
//	{
//		WhatToDoNext(6);
//	}
//
//Begin:
 //  WanderTime=Level.TimeSeconds-WanderStartTime;
  // if(WanderTime > MaxWanderTime && Master ==none){
   //     Pawn.Died( self, class'Suicided', Pawn.Location );
   //     Pawn.Health=0;
     //Level.Game.Broadcast(self,"Healthbot didn't want to live",'say');
    // }
//
//
//	WaitForLanding();
//Camping:
//	Pawn.Acceleration = vect(0,0,0);
//	Focus = None;
//	FocalPoint = VRand();
//	NearWall(MINVIEWDIST);
//	FinishRotation();
//	Sleep(2 + FRand());
//Moving:
//	WaitForLanding();
//	PickDestination();
//WaitForAnim:
//	if ( PROTECTORBOT(Pawn).bShotAnim )
//	{
//		Sleep(0.5);
//		Goto('WaitForAnim');
//	}
//	MoveTo(Destination,,true);
//	if ( Pawn.bCanFly && (Physics == PHYS_Walking) )
//		SetPhysics(PHYS_Flying);
//	//WhatToDoNext(8);
//	if(bTeamGame)
//	   findNewMasterOnTeam(TeamIndex);
//	if(Master != none){
//	   ChooseAttackMode();
//	   }
//
//	Goto('Begin');
//}
//function Pawn findNewMasterOnTeam(int TeamIndex){
//    local float MinDist;
//    local float TempDist;
//    local Controller BestController;
//    //local int counter;
//    local Controller C;
//
//    MinDist = 0;
//
//    //local GameReplicationInfo GRI;
//
//    //GRI = Level.Game.GameReplicationInfo;
//
//    if(!bTeamGame)
//        return none;
//
//   // if(GRI == none)
//    //    return;
//    //for(counter = 0; counter < GRI.Teams[TeamIndex].get
//    for(C = Level.ControllerList; C!=none; C = C.nextController){
//        if(C != none && C.Pawn != none && C.PlayerReplicationInfo != none && C.PlayerReplicationInfo.Team != none &&
//            C.PlayerReplicationInfo.Team.TeamIndex == TeamIndex){
//            TempDist = VSize(C.Pawn.Location - Pawn.location);
//            if(MinDist == 0 || TempDist  < minDist){
//                MinDist = TempDist;
//                BestController = C;
//              }
//        }
//    }
//    if(BestController == none)
//        return none;
//    else{
//        //log("found new master!");
//        return BestController.Pawn;
//        }
//}
//
// altered to only accept a master if they have none
//for team games, set the master to the most appropriate team player in the area
//function Pawn findBestMaster(){
//
//    local Controller C;
 //   local Controller BestController;
//
    //first find the visible teammate with the least health
//    for(C = Level.ControllerList; C != none; C = C.nextController){
//        if(C.Pawn != none && C.Pawn.IsA('xpawn') && C.PlayerReplicationInfo!= none && C.PlayerReplicationInfo.Team != none && C.PlayerReplicationInfo.Team.TeamIndex == TeamIndex && C.Pawn.Health > 0 ){
//           if(CanSee(C.Pawn)){
//                BestController = C;
//                }
//            }
//        }
    //now compare with the master's health
//    if(Master == none)
//        return BestController.pawn;
//    else return Master.pawn;
//
//}

function FollowMaster()
{
	if ( VSize(Instigator.Controller.Pawn.Location - Pawn.Location) > 1000 || VSize(Instigator.Controller.Pawn.Velocity) > Instigator.Controller.Pawn.WalkingPct * Instigator.Controller.Pawn.GroundSpeed
	     || !LineOfSightTo(Instigator.Controller.Pawn) )
	{
		GoalString = "Follow Master "$Instigator.Controller.PlayerReplicationInfo.PlayerName;
		if (FindBestPathToward(Instigator.Controller.pawn, false, Instigator.bCanPickupInventory))
		{
			if ( Enemy != None )
				GotoState('Fallback');
			else
				GotoState('Roaming');

			return;
		}
	}

	GoalString = "Wander or Camp at "$Level.TimeSeconds;
	WanderOrCamp(true);
}



function NotifyKilled(Controller Killer, Controller Killed, pawn KilledPawn)
{
	if (Killer == self || Killer == owner)
		Celebrate();
	if (KilledPawn == Enemy)
	{
		Enemy = None;
		FindNewEnemy();
	}
}

state RestFormation
{
	function BeginState()
	{
		Enemy = None;
		Pawn.bCanJump = false;
		Pawn.bAvoidLedges = true;
		Pawn.bStopAtLedges = true;
		Pawn.SetWalking(true);
		MinHitWall += 0.15;
		if (pet.InstigatorController != None && pet.InstigatorController.Pawn != None)
			StartMonitoring(pet.InstigatorController.Pawn, 1000);
	}
}

state Fallback extends MoveToGoalWithEnemy
{
	function MayFall()
	{
		Pawn.bCanJump = ( (MoveTarget != None)
					&& ((MoveTarget.Physics != PHYS_Falling) || !MoveTarget.IsA('Pickup')) );
	}

Begin:
	SwitchToBestWeapon();
	WaitForLanding();

Moving:
	if (InventorySpot(MoveTarget) != None)
		MoveTarget = InventorySpot(MoveTarget).GetMoveTargetFor(self,0);
	MoveToward(MoveTarget,FaceActor(1),,ShouldStrafeTo(MoveTarget));
	WhatToDoNext(14);
	if ( bSoaking )
		SoakStop("STUCK IN FALLBACK!");
	goalstring = goalstring$" STUCK IN FALLBACK!";
}

function PawnDied(Pawn P)
{
	Destroy();
}

simulated event Destroyed()
{
	if(Role < ROLE_Authority)
		return;

	if(PlayerReplicationInfo != None)
	{
		//Make sure the game is ended if a Sentinel is the last thing killed in Invasion/LMS.
		PlayerReplicationInfo.bOutOfLives = true;
		Deathmatch(Level.Game).CheckMaxLives(PlayerReplicationInfo);

		PlayerReplicationInfo.Destroy();
	}

	RemoveController();
}

defaultproperties
{
     PawnClass=Class'SENTINELSTEROIDS.PROTECTORBOT'
}
