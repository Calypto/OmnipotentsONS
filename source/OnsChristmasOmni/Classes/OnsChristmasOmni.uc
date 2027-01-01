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

// WebAdmin and the Rules tab make one page for each settings group.
const SettingsGroup = "OnsChristmasOmni";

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

// Santa bags (from TheCatcher's Santa Bags V1.1). bSantaBags turns them on or off.
var config bool bSantaBags;
var config bool bTeamColoredBags;
var config int  MaxBagHeads;		// 0: no heads, always full-size bags
var config int  InitialBagHeads;
var config float EmptyBagDepthPercent, EmptyBagWidthPercent;	// size of an empty bag (0-1)
var localized string BagDisplayText[4], BagDescText[4];

// Candy canes on the weapon lockers (from TheCatcher's Candy Canes V1.1).
var config bool bCandyCanes;
var localized string CandyCanesDisplayText, CandyCanesDescText;

// No banner or mutator notices in the server and client logs. Errors and the messages picked with
// DebugLogFlags (none by default) are still logged.
var config bool bDisableLogMessages;
var localized string DisableLogDisplayText, DisableLogDescText;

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
var bool bOptionsSet;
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
var OnsCClient Client;		// the one replicated actor, shared by all players
var OnsCRules Rules;		// only with bags that collect heads
// Tree mesh each core class should show. Actor.StaticMesh is const, so the core classes'
// Default.StaticMesh cannot be set from script; ONSPowerCore.PowerCoreReset() puts that
// default back on a round reset, and Tick() then restores the tree (bRestoreTreeMeshes).
var array< class<ONSPowerCore> > TreeCoreClasses;
var array<StaticMesh> TreeCoreMeshes;
var bool bRestoreTreeMeshes;

function PostBeginPlay()
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".PostBeginPlay: Called" );

	Super.PostBeginPlay();
	if ( !bDisableLogMessages )
		{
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
		log("# bSantaBags="$bSantaBags);
		log("# bCandyCanes="$bCandyCanes);
		}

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
				
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
				Log( "****"@ModuleName$".PostBeginPlay: Replacing Onslaught Messages" );
			ReplaceONSMessages( class'ONSOnslaughtMessage' );
			}
		SetTimer( 2, True );	

		}
}

// Tick only has Onslaught work to do (setup, tree fixes), so it stays off in other games.
// Disabled here, not in PostBeginPlay: SetInitialState's GotoState would re-enable it.
simulated event SetInitialState()
{
	Super.SetInitialState();
	if ( !bActive )
		Disable('Tick');
}

// Decides which options apply and tells the clients. Called on the first Tick or Timer, when all
// mutators are there.
final function SetupOptions()
{
local Mutator M;
local bool bUseBags, bUseCanes;

	bOptionsSet = True;
	bUseBags = bSantaBags;
	bUseCanes = bCandyCanes;

	// Look for other Santa Cap, Santa Bag and Candy Cane mutators and disable ours if they exist
	for ( M=Level.Game.BaseMutator; M!=None; M=M.NextMutator )
		{
		if ( bUseCaps && !AlwaysUseCaps && ( ( M.GroupName == "Capture The Tree" ) || ( M.GroupName == "SantaHat" ) ) )
			{
			if ( !bDisableLogMessages )
				Log( "****"@ModuleName$".SetupOptions: Found"@M.GroupName$", not using ONS Christmas Hats! To use ONS Christmas Hats set AlwaysUseCaps" );
			bUseCaps = False;
			}
		else if ( bUseBags && ( M.GroupName == "SantaBags" ) )
			{
			if ( !bDisableLogMessages )
				Log( "****"@ModuleName$".SetupOptions: Found the Santa Bags mutator, not using ONS Christmas Santa Bags!" );
			bUseBags = False;
			}
		else if ( bUseCanes && ( M.GroupName == "CandyCanes" ) )
			{
			if ( !bDisableLogMessages )
				Log( "****"@ModuleName$".SetupOptions: Found the Candy Canes mutator, not using ONS Christmas Candy Canes!" );
			bUseCanes = False;
			}
		}

	if ( !bActive && !bUseCaps && !bUseBags && !bUseCanes )
		return;

	Client = Spawn(class'OnsCClient');
	if ( Client == None )
		{
		Log( "****"@ModuleName$".SetupOptions: Could not spawn OnsCClient");
		return;
		}
	Client.bTrees = bActive;
	Client.bHats = bUseCaps;
	Client.bCandyCanes = bUseCanes;
	Client.bLogMessages = !bDisableLogMessages;
	if ( !bUseBags )
		return;

	Client.bBags = True;
	Client.bTeamColoredBags = bTeamColoredBags;
	Client.MaxBagHeads = Clamp( MaxBagHeads, 0, 99 );
	Client.InitialBagHeads = Clamp( InitialBagHeads, 0, Client.MaxBagHeads );
	Client.EmptyBagWidth = EmptyBagWidthPercent;
	Client.EmptyBagDepth = EmptyBagDepthPercent;
	if ( Client.MaxBagHeads > 0 )
		{
		Rules = Spawn(class'OnsCRules');
		if ( Rules != None )
			{
			Rules.Client = Client;
			Level.Game.AddGameModifier( Rules );
			}
		}
}

// The hats and bags are client-side (OnsCClient); only the head count starts over here.
function ModifyPlayer(Pawn Other)
{
	if ( ( Rules != None ) && ( Other.PlayerReplicationInfo != None ) )
		Client.ResetHeads( Other.PlayerReplicationInfo.PlayerID );
	Super.ModifyPlayer(Other);
}

simulated function Reset()
{
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$".Reset: Called" );

	Super.Reset();

	// The tree work below is Onslaught-only (Timer and Tick need an ONSOnslaughtGame).
	if ( !bActive )
		return;

	// ONSOnslaughtGame resets the cores after us, in the same call; restore their trees next Tick.
	bRestoreTreeMeshes = True;
	bInitialTreeSMCouldBeWrong = True;
	bFinalTreeSMCouldBeWrong = True;
	iTimerCount = 3;
	SetTimer( 2, True );	
	Enable('Tick');
}

simulated function Timer()
{
local bool				bSwap;
local ONSOnslaughtGame	cONSOnslaughtGame;
local ONSPowerCore		cONSPowerCoreRed, cONSPowerCoreBlue;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called_Timer ) )
		Log( "****"@ModuleName$".Timer: Called" );

	if ( ! bOptionsSet )
		SetupOptions();

	if ( ! bActive )	// not Onslaught
		{
		SetTimer( 0, False );
		return;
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

			if ( Client != None )
				Client.UpdateTrees( bSwap );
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

// Only runs in Onslaught (see SetInitialState), and only while the trees need checking.
simulated function Tick(float DeltaTime)
{
local ONSOnslaughtGame cONSOnslaughtGame;
local ONSPowerCore cONSPowerCoreRed, cONSPowerCoreBlue;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called_Tick ) )
		Log( "****"@ModuleName$".Tick: Called" );

	if ( ! bOptionsSet )
		SetupOptions();

	if ( bRestoreTreeMeshes )
		{
		bRestoreTreeMeshes = False;
		RestoreTreeMeshes();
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
			Disable('Tick');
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
	else
		Disable('Tick');	// until Reset()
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

static function FillPlayInfo(PlayInfo PlayInfo)
{
	Super.FillPlayInfo(PlayInfo);

	PlayInfo.AddSetting(SettingsGroup, "bSantaBags", default.BagDisplayText[0], 0, 1, "Check");
	PlayInfo.AddSetting(SettingsGroup, "bTeamColoredBags", default.BagDisplayText[1], 0, 1, "Check");
	PlayInfo.AddSetting(SettingsGroup, "MaxBagHeads", default.BagDisplayText[2], 0, 1, "Text", "2;0:99");
	PlayInfo.AddSetting(SettingsGroup, "InitialBagHeads", default.BagDisplayText[3], 0, 1, "Text", "2;0:99");
	PlayInfo.AddSetting(SettingsGroup, "bCandyCanes", default.CandyCanesDisplayText, 0, 1, "Check");
	PlayInfo.AddSetting(SettingsGroup, "bDisableLogMessages", default.DisableLogDisplayText, 0, 1, "Check");
}

static event string GetDescriptionText(string PropName)
{
	switch ( PropName )
		{
		case "bSantaBags":			return default.BagDescText[0];
		case "bTeamColoredBags":	return default.BagDescText[1];
		case "MaxBagHeads":			return default.BagDescText[2];
		case "InitialBagHeads":		return default.BagDescText[3];
		case "bCandyCanes":			return default.CandyCanesDescText;
		case "bDisableLogMessages":	return default.DisableLogDescText;
		}
	return Super.GetDescriptionText(PropName);
}

defaultproperties
{
     bSantaBags=True
     bCandyCanes=True
     bDisableLogMessages=True
     MaxBagHeads=6
     EmptyBagDepthPercent=0.330000
     EmptyBagWidthPercent=0.500000
     BagDisplayText(0)="Santa Bags"
     BagDisplayText(1)="Team Colored Santa Bags"
     BagDisplayText(2)="Santa Bag Maximum Heads"
     BagDisplayText(3)="Santa Bag Initial Heads"
     BagDescText(0)="Give every player a Santa bag that fills up with the heads of their victims."
     BagDescText(1)="Color the Santa bags by team instead of making them all red."
     BagDescText(2)="How many heads fit in a Santa bag. If 0, the bags are always full size and hold no heads."
     BagDescText(3)="How many heads are in a new Santa bag. Each frag adds one."
     CandyCanesDisplayText="Candy Canes"
     CandyCanesDescText="Turn the center post of every weapon locker into a candy cane."
     DisableLogDisplayText="Disable Log Messages"
     DisableLogDescText="Keep the ONS Christmas banner, settings, and notices out of the server and client logs."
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
