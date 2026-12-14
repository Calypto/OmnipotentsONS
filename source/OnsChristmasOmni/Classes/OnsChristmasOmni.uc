//=============================================================================
// OnsChristmasOmni -- This baby does it all.
//=============================================================================
class OnsChristmasOmni extends Mutator;

// Trees, Santa hat and textures, carried out of the 2023 OnsChristmasV21.u (see Resources\README.txt).
#exec OBJ LOAD FILE=..\OnsChristmasOmni\Resources\OnsChristmasRes.u PACKAGE=OnsChristmasOmni

// Wreath rebuilt on the stock PowerNode skeleton (Models\make_wreath_psk.py): spins upright about its own center.
#exec MESH MODELIMPORT MESH=XMasWreathNull MODELFILE=Models\XMasWreathNull.psk
#exec MESH ORIGIN MESH=XMasWreathNull X=0 Y=0 Z=0 YAW=0 PITCH=0 ROLL=0
#exec MESH SCALE MESH=XMasWreathNull X=1.0 Y=1.0 Z=1.0
#exec MESH SETTEXTURE MESH=XMasWreathNull NUM=0 TEXTURE=XMasWreathBlueUtx

var config string RedTeamPowerCoreString, BlueTeamPowerCoreString;
var config string RedPowerCoreAttackedString, BluePowerCoreAttackedString;
var config string RedPowerNodeAttackedString, BluePowerNodeAttackedString;
var config string RedPowerCoreDestroyedString, BluePowerCoreDestroyedString;
var config string RedPowerNodeDestroyedString, BluePowerNodeDestroyedString;
var config string RedPowerCoreCriticalString, BluePowerCoreCriticalString;
var config string RedPowerCoreVulnerableString, BluePowerCoreVulnerableString;
var config string RedPowerNodeUnderConstructionString, BluePowerNodeUnderConstructionString;
var config string RedPowerCoreDamagedString, BluePowerCoreDamagedString;
var config string RedPowerNodeSeveredString, BluePowerNodeSeveredString;
var config string InvincibleCoreString;
var config string UnattainableNodeString;
var config string PressUseToTeleportString;
var config string PowerCoresAreDrainingString;
var config string UnhealablePowerCoreString;
var config bool AlwaysUseCaps;
var config int DebugLogFlags;
var int DebugLogFlags_Info;
var int DebugLogFlags_Tick;
var int DebugLogFlags_Timer;
var int DebugLogFlags_CheckReplacement;
var int DebugLogFlags_Called;
var int DebugLogFlags_Called_Tick;
var int DebugLogFlags_Called_Timer;
var int DebugLogFlags_Called_CheckReplacement;
var string ModuleName;

var bool bInitialized;
var bool bTimerCalled;
var bool bUseCaps;
var bool bActive;
var bool bFinalTreeSMCouldBeWrong;
var bool bInitialTreeSMCouldBeWrong;
var int iTimerCount;
var StaticMesh XMasTreeDeadUsx;
var StaticMesh XMasTreeRedLiveUsx;
var StaticMesh XMasTreeBlueLiveUsx;
var Material XMasTreeDeadUtx;
var Material XMasTreeRedLiveUtx;
var Material XMasTreeBlueLiveUtx;
var Material XMasWreathRedConstructingUtx[2];
var Material XMasWreathRedActiveUtx[2];
var Material XMasWreathBlueConstructingUtx[2];
var Material XMasWreathBlueActiveUtx[2];
var mesh XMasWreathMesh;
var array<OnsCClient> acOnsCClient;
// Tree mesh each core class should show. Actor.StaticMesh is const, so the core classes'
// Default.StaticMesh cannot be set from script; ONSPowerCore.PowerCoreReset() puts that
// default back on a round reset, and Tick() then restores the tree (bRestoreTreeMeshes).
var array< class<ONSPowerCore> > TreeCoreClasses;
var array<StaticMesh> TreeCoreMeshes;
var bool bRestoreTreeMeshes;

var int CurrentID;
function PostBeginPlay()
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".PostBeginPlay: Called" );

	Super.PostBeginPlay();
	log("###############################");
	log("#        ONS Christmas        #");
	log("#         UT2004 Omni         #");
	log("#       By TheCatcher         #");
	log("#  Christmas Caps by Dr.SiN   #");
	log("#    Inspired by Dr.SiN's     #");
	log("#    CaptureTheTree for UT    #");
	log("###############################");
	log("# Config: UT2004.ini");
	log("# [OnsChristmasOmni.OnsChristmasOmni]");
	log("# AlwaysUseCaps="$AlwaysUseCaps);

	if ( ! bInitialized )
		{
		bInitialized = true;

		if ( Level.Game.IsA('ONSOnslaughtGame') )
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
				Log( "****"@ModuleName$".PostBeginPlay: ONSOnslaught Game");
			bActive=True;
			bFinalTreeSMCouldBeWrong = True;
			bInitialTreeSMCouldBeWrong = True;
			iTimerCount = 3;
			CurrentID = 0;
				
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
				Log( "****"@ModuleName$".PostBeginPlay: Replacing Onslaught Messages" );
			ReplaceONSMessages( class'ONSOnslaughtMessage' );
			}
		SetTimer( 2, True );	

		}
}

// Tick only has Onslaught work to do (player joins, tree fixes), so it stays off in other games.
// Disabled here, not in PostBeginPlay: SetInitialState's GotoState would re-enable it.
simulated event SetInitialState()
{
	Super.SetInitialState();
	if ( !bActive )
		Disable('Tick');
}

function ModifyPlayer(Pawn Other)
{
	local OnsChristmasHat Hat;

	if ( ( unrealPawn(Other) !=none ) && ( bUseCaps ) )
		{
		Hat = spawn(class'OnsChristmasHat', Other,,location,rotation);
		if ( Hat != None )
			{
			Hat.AttachTo(Other);
			Hat.bTerminate = False;
			}
		}

	if ( NextMutator != None )
		NextMutator.ModifyPlayer(Other);
}

simulated function Reset()
{
local OnsChristmasHat Hat;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".Reset: Called" );

	Super.Reset();

	ForEach DynamicActors(Class'OnsChristmasHat', Hat)
		Hat.bTerminate = True;

	// The tree work below is Onslaught-only (Timer and Tick need an ONSOnslaughtGame).
	if ( !bActive )
		return;

	// ONSOnslaughtGame resets the cores after us, in the same call; restore their trees next Tick.
	bRestoreTreeMeshes = True;
	bInitialTreeSMCouldBeWrong = True;
	bFinalTreeSMCouldBeWrong = True;
	iTimerCount = 3;
	SetTimer( 2, True );	
}

simulated function Timer()
{
local int				i;
local bool				bSwap;
local ONSOnslaughtGame	cONSOnslaughtGame;
local ONSPowerCore		cONSPowerCoreRed, cONSPowerCoreBlue;
local Mutator M;
local OnsChristmasHat Hat;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called_Timer ) )
		Log( "****"@ModuleName$".Timer: Called" );

	if ( ! bTimerCalled )	// If this is the first time
		{					// Look for other Santa Cap mutators and disable us if they exist
		bTimerCalled = True;
		if ( ! AlwaysUseCaps )
			{
			for ( M=Level.Game.BaseMutator; M!=None; M=M.NextMutator )
				{
				if ( M.GroupName == "Capture The Tree" )
					{
					Log( "****"@ModuleName$".Timer: Found Capture The Tree, not using ONS Christmas Hats! To use ONS Christmas Hats set AlwaysUseCaps" );
					bUseCaps = False;
					break;
					}
				if ( M.GroupName == "SantaHat" )
					{
					Log( "****"@ModuleName$".Timer: Found SantaHat, not using ONS Christmas Hats! To use ONS Christmas Hats set AlwaysUseCaps" );
					bUseCaps = False;
					break;
					}
				}
			}

		if ( ! bUseCaps )
			{
			ForEach DynamicActors(Class'OnsChristmasHat', Hat)
				Hat.bTerminate = True;
			}

		if ( ! bActive )	// not Onslaught
			{
			SetTimer( 0, False );
			return;
			}
		}
		
	if ( iTimerCount > 0 )
		{
		cONSOnslaughtGame = ONSOnslaughtGame( Level.Game );
		if ( cONSOnslaughtGame.bSwapSidesAfterReset )
			{
			bSwap = cONSOnslaughtGame.bSidesAreSwitched;
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Timer ) )
				{
				if ( bSwap )
					Log( "****"@ModuleName$".Timer: Sides are switched and the tree colors could be wrong.");
				else
					Log( "****"@ModuleName$".Timer: Sides are NOT switched but the tree colors could be wrong.");
				}

			// The red final core always gets the red tree and the blue one the blue tree;
			// the clients swap the skins (UpdateTrees) when the sides are switched.
			cONSPowerCoreRed = cONSOnslaughtGame.PowerCores[cONSOnslaughtGame.FinalCore[0]];
			cONSPowerCoreBlue = cONSOnslaughtGame.PowerCores[cONSOnslaughtGame.FinalCore[1]];

			cONSPowerCoreRed.SetStaticMesh(XMasTreeRedLiveUsx);
			RememberTreeMesh(cONSPowerCoreRed, XMasTreeRedLiveUsx);
			cONSPowerCoreRed.Skins = cONSPowerCoreRed.RedConstructingSkins;

			cONSPowerCoreBlue.SetStaticMesh(XMasTreeBlueLiveUsx);
			RememberTreeMesh(cONSPowerCoreBlue, XMasTreeBlueLiveUsx);
			cONSPowerCoreBlue.Skins = cONSPowerCoreBlue.BlueConstructingSkins;

			if ( 0 != ( DebugLogFlags & DebugLogFlags_Timer ) )
				{
				Log( "****"@ModuleName$".Timer: Changing PowerCore"@cONSOnslaughtGame.FinalCore[0]@"StaticMesh to StaticMesh with Red Texture");
				Log( "****"@ModuleName$".Timer: Changing PowerCore"@cONSOnslaughtGame.FinalCore[1]@"StaticMesh to StaticMesh with Blue Texture");
				}

			for (i = 0; i < acOnsCClient.length; i++)
				{
				if ( acOnsCClient[ i ] != None )
					{
					if ( 0 != ( DebugLogFlags & DebugLogFlags_Timer ) )
						Log( "****"@ModuleName$".Timer: Calling UpdateTrees for Player Number:"@i );
					acOnsCClient[ i ].UpdateTrees( bSwap, 0 );
					}
				}
			}

		iTimerCount--;
		if ( iTimerCount <= 0 )
			{
			SetTimer( 0, False );

			// Since we are calling this routine outside of the Game's Timer context, 
			// insure we don't over decrement iTimerCount
			iTimerCount = 0;
			}
		else
			SetTimer( 2, False );
		}
}

// Only runs in Onslaught (see SetInitialState).
simulated function Tick(float DeltaTime)
{
local Controller C;
local ONSOnslaughtGame cONSOnslaughtGame;
local ONSPowerCore cONSPowerCoreRed, cONSPowerCoreBlue;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called_Tick ) )
		Log( "****"@ModuleName$".Tick: Called" );

	if ( bRestoreTreeMeshes )
		{
		bRestoreTreeMeshes = False;
		RestoreTreeMeshes();
		}

	// Look for New Players
	while ( Level.Game.CurrentID > CurrentID ) // at least one new player has joined
		{
		// Re-doing this for loop for each while invocation is sort of kludgy, 
		// but if a player leaves while we are in the loop, 
		// the loop context appears to get corrupted and we will error out
		for( C=Level.ControllerList; C!=None; C=C.NextController )
			if ( ( PlayerController(C) != None ) && ( C.PlayerReplicationInfo != None ) && ( C.PlayerReplicationInfo.PlayerID == CurrentID ) )
				break;
		CurrentID++;

		if ( C != None )	// the loop only stops early on a PlayerController
			PlayerJoin(PlayerController(C));
		}

	// Check the tree colors
	if ( bInitialTreeSMCouldBeWrong || bFinalTreeSMCouldBeWrong )
		{
		cONSOnslaughtGame = ONSOnslaughtGame( Level.Game );
		if ( !cONSOnslaughtGame.bSwapSidesAfterReset )
			{
			// Without side swapping there is nothing to correct; Reset() re-arms both checks.
			bInitialTreeSMCouldBeWrong = False;
			bFinalTreeSMCouldBeWrong = False;
			return;
			}

		if ( bInitialTreeSMCouldBeWrong )
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Tick ) )
				Log( "****"@ModuleName$".Tick: Sides changing is enabled so the tree colors could be wrong, calling Timer to correct them.");
			// For some reason changing the initial first base tree color on the odd levels doesn't work, so try redoing it a few seconds latter
			// And if that doesn't work get a bigger hammer, this peg will fit eventually
			iTimerCount = 3;
			Timer();
			bInitialTreeSMCouldBeWrong = False;
			}

		if ( bFinalTreeSMCouldBeWrong )
			{
			cONSPowerCoreRed = cONSOnslaughtGame.PowerCores[cONSOnslaughtGame.FinalCore[0]];
			cONSPowerCoreBlue = cONSOnslaughtGame.PowerCores[cONSOnslaughtGame.FinalCore[1]];
			if ( ( cONSPowerCoreRed.DefenderTeamIndex == 2 ) || ( cONSPowerCoreBlue.DefenderTeamIndex == 2 ) )
				{
				if ( cONSOnslaughtGame.bSidesAreSwitched )
					{
					cONSPowerCoreRed.SetStaticMesh(XMasTreeRedLiveUsx);
					cONSPowerCoreRed.Skins = cONSPowerCoreRed.RedConstructingSkins;

					cONSPowerCoreBlue.SetStaticMesh(XMasTreeBlueLiveUsx);
					cONSPowerCoreBlue.Skins = cONSPowerCoreBlue.BlueConstructingSkins;

					if ( 0 != ( DebugLogFlags & DebugLogFlags_Tick ) )
						{
						Log( "****"@ModuleName$".Tick: Changing Final PowerCore"@cONSOnslaughtGame.FinalCore[0]@"StaticMesh to StaticMesh with Red Texture");
						Log( "****"@ModuleName$".Tick: Changing Final PowerCore"@cONSOnslaughtGame.FinalCore[1]@"StaticMesh to StaticMesh with Blue Texture");
						}
					}
				bFinalTreeSMCouldBeWrong = False;
				}
			}
		}
}

//------------------------------------------------------------------------------------------------
final function PlayerJoin(PlayerController Player)
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".PlayerJoin: Called" );

	if(!Player.IsA('XPlayer')) // weed out spectators and non-players.
		return;   

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
		Log( "****"@ModuleName$".PlayerJoin: Player Number:"@Player.PlayerReplicationInfo.PlayerID@Player.PlayerReplicationInfo.PlayerName $ ", " $ Player.GetPlayerNetworkAddress());
	AddClientReplicationInfo(Player);
}

//------------------------------------------------------------------------------------------------
final function AddClientReplicationInfo(PlayerController Player)
{
local OnsCClient cOnsCClient;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".AddClientReplicationInfo: Called" );

	Log( "****"@ModuleName$".AddClientReplicationInfo: Spawning OnsCClient");
	cOnsCClient = Spawn(class 'OnsChristmasOmni.OnsCClient',Player,,Player.Location);
	if (cOnsCClient==None)
		{
		Log( "****"@ModuleName$".AddClientReplicationInfo:  Could not spawn OnsCClient");
		}
	else
		{
		cOnsCClient.VersionNumber = 2.1;
		acOnsCClient[ acOnsCClient.Length ] = cOnsCClient;
		if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
			Log( "****"@ModuleName$".AddClientReplicationInfo: Spawned OnsCClient");
		}
		
}

// Drop the leaving player's OnsCClient (it would otherwise outlive its owner for the rest of the map).
function NotifyLogout(Controller Exiting)
{
local int i;

	for ( i = acOnsCClient.Length - 1; i >= 0; i-- )
		if ( ( acOnsCClient[i] == None ) || ( acOnsCClient[i].Owner == Exiting ) )
			{
			if ( acOnsCClient[i] != None )
				acOnsCClient[i].Destroy();
			acOnsCClient.Remove(i, 1);
			}

	Super.NotifyLogout(Exiting);
}

// The message strings are class defaults and outlive the map: put the stock ones back.
function ServerTraveling(string URL, bool bItems)
{
	if ( bActive )
		class'OnsCRestore'.static.RestoreONSMessages();
	Super.ServerTraveling(URL, bItems);
}

// Runs for every actor the server spawns: keep the common path short.
function bool CheckReplacement(Actor Other, out byte bSuperRelevant)
{
	local ONSPowerCore Core;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called_CheckReplacement ) )
		Log( "****"@ModuleName$".CheckReplacement: Called" );

	if (bActive)
		{
		Core = ONSPowerCore(Other);
		if ( Core != None )
			{
			// Match cores by team, not by class: custom cores such as OnslaughtSpecials2's
			// ONSPowerCoreSpecialRed/Blue extend ONSPowerCore directly. Nodes are never bFinalCore.
			// default.DefenderTeamIndex is the core's own side, as in the game's side swap.
			if ( Core.bFinalCore )
				{
				if ( Core.default.DefenderTeamIndex == 0 )
					{
					if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
						Log( "****"@ModuleName$".CheckReplacement: Replacing Red PowerCore" );
					ReplaceONSPowerCoreRed( Core );
					}
				else
					{
					if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
						Log( "****"@ModuleName$".CheckReplacement: Replacing Blue PowerCore" );
					ReplaceONSPowerCoreBlue( Core );
					}
				}
			}
		else if ( Other.IsA('ONSPowerNodeEnergySphere') )
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
				Log( "****"@ModuleName$".CheckReplacement: Replacing ONSPowerNodeEnergySphere" );
			ReplaceONSPowerNodeEnergySphere( ONSPowerNodeEnergySphere(Other) );
			}
		}

	bSuperRelevant = 0;
	return true;
}

simulated final function ReplaceONSPowerCoreRed( ONSPowerCore cONSPowerCore)
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".ReplaceONSPowerCoreRed: Called" );

	cONSPowerCore.SetStaticMesh(XMasTreeRedLiveUsx);
	RememberTreeMesh(cONSPowerCore, XMasTreeRedLiveUsx);
	ReplaceONSPowerCoreCommon( cONSPowerCore );
}

simulated final function ReplaceONSPowerCoreBlue( ONSPowerCore cONSPowerCore)
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".ReplaceONSPowerCoreBlue: Called" );

	cONSPowerCore.SetStaticMesh(XMasTreeBlueLiveUsx);
	RememberTreeMesh(cONSPowerCore, XMasTreeBlueLiveUsx);
	ReplaceONSPowerCoreCommon( cONSPowerCore );
}

simulated final function ReplaceONSPowerCoreCommon( ONSPowerCore cONSPowerCore)
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".ReplaceONSPowerCoreCommon: Called" );

	// Instance values only: the engine never reads these from the class defaults, and class
	// defaults outlive a map change (they would put tree textures on the next map's cores).
	cONSPowerCore.DeadStaticMesh = XMasTreeDeadUsx;
	cONSPowerCore.RedConstructingSkins[0] = XMasTreeRedLiveUtx;
	cONSPowerCore.RedActiveSkins[0] = XMasTreeRedLiveUtx;
	cONSPowerCore.BlueConstructingSkins[0] = XMasTreeBlueLiveUtx;
	cONSPowerCore.BlueActiveSkins[0] = XMasTreeBlueLiveUtx;
}

simulated final function ReplaceONSPowerNodeEnergySphere( ONSPowerNodeEnergySphere cONSPowerNodeEnergySphere)
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".ReplaceONSPowerNodeEnergySphere: Called" );

	cONSPowerNodeEnergySphere.LinkMesh(XMasWreathMesh);
	cONSPowerNodeEnergySphere.RedConstructingSkins[0] = XMasWreathRedConstructingUtx[0];
	cONSPowerNodeEnergySphere.RedConstructingSkins[1] = XMasWreathRedConstructingUtx[1];
	cONSPowerNodeEnergySphere.BlueConstructingSkins[0] = XMasWreathBlueConstructingUtx[0];
	cONSPowerNodeEnergySphere.BlueConstructingSkins[1] = XMasWreathBlueConstructingUtx[1];
	cONSPowerNodeEnergySphere.RedActiveSkins[0] = XMasWreathRedActiveUtx[0];
	cONSPowerNodeEnergySphere.RedActiveSkins[1] = XMasWreathRedActiveUtx[1];
	cONSPowerNodeEnergySphere.BlueActiveSkins[0] = XMasWreathBlueActiveUtx[0];
	cONSPowerNodeEnergySphere.BlueActiveSkins[1] = XMasWreathBlueActiveUtx[1];
}

simulated final function ReplaceONSMessages( class<ONSOnslaughtMessage> ONSOnslaughtMessage)
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".ReplaceONSMessages: Called" );

    ONSOnslaughtMessage.Default.RedTeamPowerCoreString = RedTeamPowerCoreString;
    ONSOnslaughtMessage.Default.BlueTeamPowerCoreString = BlueTeamPowerCoreString;
    ONSOnslaughtMessage.Default.InvincibleCoreString = InvincibleCoreString;
    ONSOnslaughtMessage.Default.UnattainableNodeString = UnattainableNodeString;
    ONSOnslaughtMessage.Default.RedPowerCoreAttackedString = RedPowerCoreAttackedString;
    ONSOnslaughtMessage.Default.BluePowerCoreAttackedString = BluePowerCoreAttackedString;
    ONSOnslaughtMessage.Default.RedPowerNodeAttackedString = RedPowerNodeAttackedString;
    ONSOnslaughtMessage.Default.BluePowerNodeAttackedString = BluePowerNodeAttackedString;
    ONSOnslaughtMessage.Default.RedPowerCoreDestroyedString = RedPowerCoreDestroyedString;
    ONSOnslaughtMessage.Default.BluePowerCoreDestroyedString = BluePowerCoreDestroyedString;
    ONSOnslaughtMessage.Default.RedPowerNodeDestroyedString = RedPowerNodeDestroyedString;
    ONSOnslaughtMessage.Default.BluePowerNodeDestroyedString = BluePowerNodeDestroyedString;
    ONSOnslaughtMessage.Default.RedPowerCoreCriticalString = RedPowerCoreCriticalString;
    ONSOnslaughtMessage.Default.BluePowerCoreCriticalString = BluePowerCoreCriticalString;
    ONSOnslaughtMessage.Default.PressUseToTeleportString = PressUseToTeleportString;
    ONSOnslaughtMessage.Default.RedPowerCoreVulnerableString = RedPowerCoreVulnerableString;
    ONSOnslaughtMessage.Default.BluePowerCoreVulnerableString = BluePowerCoreVulnerableString;
    ONSOnslaughtMessage.Default.RedPowerNodeUnderConstructionString = RedPowerNodeUnderConstructionString;
    ONSOnslaughtMessage.Default.BluePowerNodeUnderConstructionString = BluePowerNodeUnderConstructionString;
    ONSOnslaughtMessage.Default.RedPowerCoreDamagedString = RedPowerCoreDamagedString;
    ONSOnslaughtMessage.Default.BluePowerCoreDamagedString = BluePowerCoreDamagedString;
    ONSOnslaughtMessage.Default.RedPowerNodeSeveredString = RedPowerNodeSeveredString;
    ONSOnslaughtMessage.Default.BluePowerNodeSeveredString = BluePowerNodeSeveredString;
    ONSOnslaughtMessage.Default.PowerCoresAreDrainingString = PowerCoresAreDrainingString;
    ONSOnslaughtMessage.Default.UnhealablePowerCoreString = UnhealablePowerCoreString;
}

// Remember the tree for this core's class (replaces the old Default.StaticMesh write).
final function RememberTreeMesh( ONSPowerCore Core, StaticMesh TreeMesh )
{
local int i;

	for ( i = 0; i < TreeCoreClasses.Length; i++ )
		if ( TreeCoreClasses[i] == Core.Class )
			{
			TreeCoreMeshes[i] = TreeMesh;
			return;
			}
	TreeCoreClasses[i] = Core.Class;
	TreeCoreMeshes[i] = TreeMesh;
}

// Put the trees back on cores that PowerCoreReset() returned to their stock mesh.
final function RestoreTreeMeshes()
{
local ONSOnslaughtGame cONSOnslaughtGame;
local ONSPowerCore Core;
local int i, j;

	cONSOnslaughtGame = ONSOnslaughtGame( Level.Game );
	if ( cONSOnslaughtGame == None )
		return;

	for ( i = 0; i < cONSOnslaughtGame.PowerCores.Length; i++ )
		{
		Core = cONSOnslaughtGame.PowerCores[i];
		if ( ( Core == None ) || ( Core.StaticMesh != Core.Default.StaticMesh ) )
			continue;
		for ( j = 0; j < TreeCoreClasses.Length; j++ )
			if ( TreeCoreClasses[j] == Core.Class )
				{
				Core.SetStaticMesh( TreeCoreMeshes[j] );
				break;
				}
		}
}

defaultproperties
{
     RedTeamPowerCoreString="Red Team Wreath Constructed!"
     BlueTeamPowerCoreString="Blue Team Wreath Constructed!"
     RedPowerCoreAttackedString="Red Team Christmas Tree is under Attack!"
     BluePowerCoreAttackedString="Blue Team Christmas Tree is under Attack!"
     RedPowerNodeAttackedString="Red Team Wreath is under Attack!"
     BluePowerNodeAttackedString="Blue Team Wreath is under Attack!"
     RedPowerCoreDestroyedString="Red Christmas Tree Destroyed"
     BluePowerCoreDestroyedString="Blue Christmas Tree Destroyed"
     RedPowerNodeDestroyedString="Red Wreath Destroyed"
     BluePowerNodeDestroyedString="Blue Wreath Destroyed"
     RedPowerCoreCriticalString="Red Christmas Tree is Critical!"
     BluePowerCoreCriticalString="Blue Christmas Tree is Critical!"
     RedPowerCoreVulnerableString="Red Christmas Tree is Vulnerable!"
     BluePowerCoreVulnerableString="Blue Christmas Tree is Vulnerable!"
     RedPowerNodeUnderConstructionString="Red Wreath under Construction!"
     BluePowerNodeUnderConstructionString="Blue Wreath under Construction!"
     RedPowerCoreDamagedString="Red Christmas Tree is at 50%!"
     BluePowerCoreDamagedString="Blue Christmas Tree is at 50%!"
     RedPowerNodeSeveredString="Red Wreath Isolated!"
     BluePowerNodeSeveredString="Blue Wreath Isolated!"
     InvincibleCoreString="You Are Unable To Damage Unlinked PowerNodes!"
     UnattainableNodeString="You Are Unable To Obtain Unlinked PowerNodes!"
     PressUseToTeleportString="Press Use to teleport to another node"
     PowerCoresAreDrainingString="PowerCores are draining!"
     UnhealablePowerCoreString="You can't heal your Christmas Tree!"
     DebugLogFlags_Info=1
     DebugLogFlags_Tick=2
     DebugLogFlags_Timer=4
     DebugLogFlags_CheckReplacement=8
     DebugLogFlags_Called=16
     DebugLogFlags_Called_Tick=32
     DebugLogFlags_Called_Timer=64
     DebugLogFlags_Called_CheckReplacement=128
     ModuleName="OnsChristmasOmni"
     bUseCaps=True
     XMasTreeDeadUsx=StaticMesh'OnsChristmasOmni.XMasTreeDeadUsx'
     XMasTreeRedLiveUsx=StaticMesh'OnsChristmasOmni.XMasTreeRedUsx'
     XMasTreeBlueLiveUsx=StaticMesh'OnsChristmasOmni.XMasTreeBlueUsx'
     XMasTreeDeadUtx=Texture'OnsChristmasOmni.XMasTreeDeadUtx'
     XMasTreeRedLiveUtx=Texture'OnsChristmasOmni.XMasTreeRedUtx'
     XMasTreeBlueLiveUtx=Texture'OnsChristmasOmni.XMasTreeBlueUtx'
     XMasWreathRedConstructingUtx(0)=Texture'OnsChristmasOmni.XMasWreathRedUtx'
     XMasWreathRedConstructingUtx(1)=FinalBlend'ONSstructureTextures.CoreGroup.InvisibleFinal'
     XMasWreathRedActiveUtx(0)=Texture'OnsChristmasOmni.XMasWreathRedUtx'
     XMasWreathRedActiveUtx(1)=FinalBlend'ONSstructureTextures.CoreBreachGroup.PowerNodeREDfb'
     XMasWreathBlueConstructingUtx(0)=Texture'OnsChristmasOmni.XMasWreathBlueUtx'
     XMasWreathBlueConstructingUtx(1)=FinalBlend'ONSstructureTextures.CoreGroup.InvisibleFinal'
     XMasWreathBlueActiveUtx(0)=Texture'OnsChristmasOmni.XMasWreathBlueUtx'
     XMasWreathBlueActiveUtx(1)=FinalBlend'ONSstructureTextures.CoreBreachGroup.PowerNodeBlueFB'
     XMasWreathMesh=SkeletalMesh'OnsChristmasOmni.XMasWreathNull'
     GroupName="OnsChristmas"
     FriendlyName="ONS Christmas Omni"
     Description="Changes the Power Cores to Christmas Trees and Power Nodes to Christmas Wreaths."
}
