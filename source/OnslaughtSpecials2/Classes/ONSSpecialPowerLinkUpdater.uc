/******************************************************************************
ONSSpecialPowerLinkUpdater

Creation date: 2010-08-14 13:32
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialPowerLinkUpdater extends GameRules dependson(ONSPowerlinkOfficialSetupSupplement);


//=============================================================================
// Variables
//=============================================================================

/** All official link setup supplements for the current map. */
var array<ONSPowerlinkOfficialSetupSupplement> OfficialSetupSupplements;

/** Custom link setup supplements for the current map. */
var array<ONSPowerlinkCustomSetupSupplement> CustomSetupSupplements;

/** Level.Game, conveniently typecasted to ONSOnslaughtGame. */
var ONSOnslaughtGame Game;

/** The last link setup name detected. */
var string LastSetupName;

/** Whether to perform a power link update even if the link setup didn't change. */
var bool bUpdatePowerLinks;

// currently active link setup supplements
var(LinkSetup) array<ONSPowerlinkOfficialSetupSupplement.TPowernodeSettings> PowernodeSettings;
var(LinkSetup) array<ONSPowerlinkOfficialSetupSupplement.TCloseActorsOverride> CloseActorsOverrides;
var(LinkSetup) array<Actor> DeactivatedActors;
var(LinkSetup) array<name> DeactivatedGroups;
var(LinkSetup) array<Actor> ActivatedActors;
var(LinkSetup) array<name> ActivatedGroups;

var int LastNumPlayers;


//=============================================================================
// Initialization
//=============================================================================

static function ONSSpecialPowerLinkUpdater GetInstance(GameInfo GI)
{
	local GameRules GR;

	if (GI == None)
		return None;

	for (GR = GI.GameRulesModifiers; GR != None; GR = GR.NextGameRules) {
		if (GR.Class == default.Class)
			return ONSSpecialPowerLinkUpdater(GR); // already exists
	}

	// spawn and register a new instance
	GR = GI.Spawn(default.Class);
	GI.AddGameModifier(GR);
	return ONSSpecialPowerLinkUpdater(GR);
}


function PreBeginPlay()
{
	local ONSPowerlinkOfficialSetupSupplement OfficialSetupSupplement;
	local array<string> CustomSetupSupplementNames;
	local int i, j, k;
	local bool bFixed;

	OfficialSetupSupplements.Length = 0;
	foreach AllActors(class'ONSPowerlinkOfficialSetupSupplement', OfficialSetupSupplement) {
		OfficialSetupSupplements[OfficialSetupSupplements.Length] = OfficialSetupSupplement;
	}

	CustomSetupSupplementNames = class'ONSPowerlinkCustomSetupSupplement'.static.GetPerObjectNames(string(Outer));
	for (i = 0; i < CustomSetupSupplementNames.Length; ++i)
		CustomSetupSupplements[CustomSetupSupplements.Length] = new(Self, CustomSetupSupplementNames[i]) class'ONSPowerlinkCustomSetupSupplement';

	Game = ONSOnslaughtGame(Level.Game);

	if (Game != None) {
		// fix incorrectly exported standalone nodes
		for (i = 0; i < Game.OfficialPowerLinkSetups.Length; ++i) {
			bFixed = False;
			for (j = 0; j < Game.OfficialPowerLinkSetups[i].LinkSetups.Length; ++j) {
				for (k = Game.OfficialPowerLinkSetups[i].LinkSetups[j].LinkedNodes.Length - 1; k >= 0; --k) {
					if (Game.OfficialPowerLinkSetups[i].LinkSetups[j].BaseNode == Game.OfficialPowerLinkSetups[i].LinkSetups[j].LinkedNodes[k]) {
						Game.OfficialPowerLinkSetups[i].LinkSetups[j].LinkedNodes.Remove(k, 1);
						bFixed = True;
					}
				}
			}
			if (bFixed) {
				log("Fixed official link setup '" $ Game.OfficialPowerLinkSetups[i].SetupName $ "'");
			}
		}
		for (i = 0; i < Game.CustomPowerLinkSetups.Length; ++i) {
			bFixed = False;
			for (j = 0; j < Game.CustomPowerLinkSetups[i].LinkSetups.Length; ++j) {
				for (k = Game.CustomPowerLinkSetups[i].LinkSetups[j].LinkedNodes.Length - 1; k >= 0; --k) {
					if (Game.CustomPowerLinkSetups[i].LinkSetups[j].BaseNode == Game.CustomPowerLinkSetups[i].LinkSetups[j].LinkedNodes[k]) {
						Game.CustomPowerLinkSetups[i].LinkSetups[j].LinkedNodes.Remove(k, 1);
						bFixed = True;
					}
				}
			}
			if (bFixed) {
				Game.CustomPowerLinkSetups[i].SaveConfig();
				log("Fixed custom link setup '" $ Game.CustomPowerLinkSetups[i].Name $ "'");
			}
		}
	}
}


//=============================================================================
// Link setup updates
//=============================================================================

/**
Update at match start, if anything changed.
Only the link setup and the player count can change before the match, so the
link network (and with it every vehicle) is no longer rebuilt unconditionally.
*/
function MatchStarting()
{
	UpdatePlayerCount();
	UpdatePowerLinks();
}


/**
Execute a scheduled update and monitor for link setup changes via the link setup editor.
*/
function Tick(float DeltaTime)
{
	// same early-out as UpdatePowerLinks(), inlined to skip a function call per tick
	if (Game != None && (bUpdatePowerLinks || LastSetupName != Game.CurrentSetupName))
		UpdatePowerLinks();
}


/**
Update right before the first player spawns at the start of a new round.
*/
function NavigationPoint FindPlayerStart(Controller Player, optional byte InTeam, optional string IncomingName)
{
	UpdatePlayerCount();
	UpdatePowerLinks();

	return Super.FindPlayerStart(Player, InTeam, IncomingName);
}


/**
Before the match starts, a player count change only schedules a link network
rebuild (which destroys and respawns every vehicle) if it enables or disables
a node through its MinPlayerCount. Previously every change rebuilt it.
*/
function UpdatePlayerCount()
{
	local int NumPlayers, i;
	local ONSPowerNodeSpecial Node;

	NumPlayers = GetNumPlayers(Level.Game);
	if (NumPlayers == LastNumPlayers)
		return;

	if (Game != None && !Level.GRI.bMatchHasBegun) {
		for (i = 0; i < Game.PowerCores.Length; ++i) {
			Node = ONSPowerNodeSpecial(Game.PowerCores[i]);
			if (Node != None && (Node.MinPlayerCount > LastNumPlayers) != (Node.MinPlayerCount > NumPlayers)) {
				bUpdatePowerLinks = True;
				break;
			}
		}
	}
	LastNumPlayers = NumPlayers;
}


static function int GetNumPlayers(GameInfo Game)
{
	local DeathMatch DMGame;
	local int NumPlayers;

	NumPlayers = Game.GetNumPlayers();
	DMGame = DeathMatch(Game);
	if (DMGame != None) {
		if (DMGame.RemainingBots > 0)
			NumPlayers += DMGame.RemainingBots;
		else if (!Game.IsInState('MatchInProgress') && !Game.GameReplicationInfo.bMatchHasBegun && Game.Level.NetMode == NM_Standalone && DMGame.InitialBots > 0)
			NumPlayers += DMGame.InitialBots;
	}
	return NumPlayers;
}


/**
Schedule an update shortly after reset, in case no players will spawn.
*/
function Reset()
{
	bUpdatePowerLinks = True;
}


/**
Update the map if the link setup changed.
*/
function UpdatePowerLinks()
{
	if (Game == None || !bUpdatePowerLinks && LastSetupName == Game.CurrentSetupName)
		return;

	bUpdatePowerLinks = False;

	// disable the previous setup's supplements
	if (LastSetupName != "")
		RemoveLinkSetup();

	// load and activate the new setup's supplements
	LoadLinkSetup(Game.CurrentSetupName);
	LastSetupName = Game.CurrentSetupName;
	ActivateLinkSetup();

	// update the power link network
	Game.ResetPowerLinks();

	// nodes were just (de)activated for this count, so FindPlayerStart() compares against it
	LastNumPlayers = GetNumPlayers(Level.Game);
}


/**
Load supplements for the specified link setup.
*/
function LoadLinkSetup(string SetupName)
{
	local int i;

	// official supplements
	for (i = 0; i < OfficialSetupSupplements.Length; ++i) {
		if (OfficialSetupSupplements[i].SetupName ~= SetupName) {
			PowernodeSettings    = OfficialSetupSupplements[i].PowernodeSettings;
			CloseActorsOverrides = OfficialSetupSupplements[i].CloseActorsOverrides;
			DeactivatedActors    = OfficialSetupSupplements[i].DeactivatedActors;
			DeactivatedGroups    = OfficialSetupSupplements[i].DeactivatedGroups;
			ActivatedActors      = OfficialSetupSupplements[i].ActivatedActors;
			ActivatedGroups      = OfficialSetupSupplements[i].ActivatedGroups;
			return;
		}
	}

	// custom supplements
	for (i = 0; i < CustomSetupSupplements.Length; ++i) {
		if (string(CustomSetupSupplements[i].Name) ~= SetupName) {
			if (!CustomSetupSupplements[i].bInitialized)
				CustomSetupSupplements[i].InitializeFor(Level);
			PowernodeSettings    = CustomSetupSupplements[i].ParsedPowernodeSettings;
			CloseActorsOverrides = CustomSetupSupplements[i].ParsedCloseActorsOverrides;
			DeactivatedActors    = CustomSetupSupplements[i].ParsedDeactivatedActors;
			DeactivatedGroups    = CustomSetupSupplements[i].DeactivatedGroups;
			ActivatedActors      = CustomSetupSupplements[i].ParsedActivatedActors;
			ActivatedGroups      = CustomSetupSupplements[i].ActivatedGroups;
			return;
		}
	}

	// no supplement information found
	PowernodeSettings.Length    = 0;
	CloseActorsOverrides.Length = 0;
	DeactivatedActors.Length    = 0;
	DeactivatedGroups.Length    = 0;
	ActivatedActors.Length      = 0;
	ActivatedGroups.Length      = 0;
}


/**
Sets countdown node announcements.
*/
function SetAnnouncements(out ONSPowerNodeSpecial.TAnnouncement TargetAnnouncements[2], array<ONSPowerNodeSpecial.TAnnouncement> SetupAnnouncements, array<ONSPowerNodeSpecial.TAnnouncement> DefaultAnnouncements)
{
	local ONSPowerNodeSpecial.TAnnouncement EmptyAnnouncement;

	if (SetupAnnouncements.Length == 0) {
		// no override, use defaults
		if (DefaultAnnouncements.Length == 0) {
			// no defaults either
			TargetAnnouncements[0] = EmptyAnnouncement;
			TargetAnnouncements[1] = EmptyAnnouncement;
		}
		else {
			TargetAnnouncements[0] = DefaultAnnouncements[0];
			TargetAnnouncements[1] = DefaultAnnouncements[Min(1, DefaultAnnouncements.Length - 1)];
		}
	}
	else {
		TargetAnnouncements[0] = SetupAnnouncements[0];
		TargetAnnouncements[1] = SetupAnnouncements[Min(1, SetupAnnouncements.Length - 1)];
	}
}


/**
Activates the current link setup.
*/
function ActivateLinkSetup()
{
	local Actor A;
	local ONSPowerNodeSpecial Node;
	local ONSPowerCoreSpecial Core;
	local int i, j;

	// apply special node settings
	for (i = 0; i < PowernodeSettings.Length; ++i) {
		Node = PowernodeSettings[i].Node;
		if (Node != None) {
			// general settings
			Node.OwnerCore                  = PowernodeSettings[i].OwnerCore;
			Node.bIsStandalone              = PowernodeSettings[i].bIsStandalone;
			Node.bNeverShielded             = PowernodeSettings[i].bNeverShielded;
			Node.bNotShieldedIfIsolated     = PowernodeSettings[i].bNotShieldedIfIsolated;
			Node.bKeepVehiclesWhenDestroyed = PowernodeSettings[i].bKeepVehiclesWhenDestroyed;
			Node.MinPlayerCount             = PowernodeSettings[i].MinPlayerCount;
			Node.CountdownTime              = PowernodeSettings[i].CountdownTime;
			Node.bCountdownDamagesEnemyCore = PowernodeSettings[i].bCountdownDamagesEnemyCore;
			Node.bStopCountdownIfIsolated   = PowernodeSettings[i].bStopCountdownIfIsolated;

			if (PowernodeSettings[i].RedCompletedEvent != '')
				Node.RealCompletedEvents[0] = PowernodeSettings[i].RedCompletedEvent;
			if (PowernodeSettings[i].BlueCompletedEvent != '')
				Node.RealCompletedEvents[1] = PowernodeSettings[i].BlueCompletedEvent;

			SetAnnouncements(Node.RealBuiltAnnouncements,          PowernodeSettings[i].BuiltAnnouncements,          Node.BuiltAnnouncements);
			SetAnnouncements(Node.RealHalfTimeAnnouncements,       PowernodeSettings[i].HalfTimeAnnouncements,       Node.HalfTimeAnnouncements);
			SetAnnouncements(Node.RealTenSecondsLeftAnnouncements, PowernodeSettings[i].TenSecondsLeftAnnouncements, Node.TenSecondsLeftAnnouncements);
			SetAnnouncements(Node.RealSuccessAnnouncements,        PowernodeSettings[i].SuccessAnnouncements,        Node.SuccessAnnouncements);
			SetAnnouncements(Node.RealDestroyedAnnouncements,      PowernodeSettings[i].DestroyedAnnouncements,      Node.DestroyedAnnouncements);
		}
	}

	// apply close actor overrides...
	if (CloseActorsOverrides.Length > 0) {
		// ...to nodes
		foreach AllActors(class'ONSPowerNodeSpecial', Node) {
			Node.RealForcedCloseActors = Node.ForcedCloseActors;

			for (i = 0; i < CloseActorsOverrides.Length; ++i) {
				if (CloseActorsOverrides[i].ClosestNode == Node) {
					// don't care about potential duplicates here, just add
					Node.RealForcedCloseActors[Node.RealForcedCloseActors.Length] = CloseActorsOverrides[i].Actor;
				}
				else {
					// make sure it's not a close actor for this node
					for (j = Node.RealForcedCloseActors.Length - 1; j >= 0; --j) {
						if (Node.RealForcedCloseActors[i] == CloseActorsOverrides[i].Actor)
							Node.RealForcedCloseActors.Remove(i, 1);
					}
				}
			}
		}

		// ...to cores
		foreach AllActors(class'ONSPowerCoreSpecial', Core) {
			Core.RealForcedCloseActors = Core.ForcedCloseActors;

			for (i = 0; i < CloseActorsOverrides.Length; ++i) {
				if (CloseActorsOverrides[i].ClosestNode == Core) {
					// don't care about potential duplicates here, just add
					Core.RealForcedCloseActors[Core.RealForcedCloseActors.Length] = CloseActorsOverrides[i].Actor;
				}
				else {
					// make sure it's not a close actor for this core
					for (j = Core.RealForcedCloseActors.Length - 1; j >= 0; --j) {
						if (Core.RealForcedCloseActors[i] == CloseActorsOverrides[i].Actor)
							Core.RealForcedCloseActors.Remove(i, 1);
					}
				}
			}
		}
	}

	// deactivate specified actors
	for (i = 0; i < DeactivatedActors.Length; ++i) {
		SetActorActive(DeactivatedActors[i], False);
	}

	// activate specified actors
	for (i = 0; i < ActivatedActors.Length; ++i) {
		SetActorActive(ActivatedActors[i], True);
	}

	// (de)activate actors in specified groups
	if (DeactivatedGroups.Length + ActivatedGroups.Length > 0) {
		foreach AllActors(class'Actor', A) {
			if (A.Group != 'None') {
				for (i = 0; i < DeactivatedGroups.Length; ++i) {
					if (IsInGroup(A, DeactivatedGroups[i]))
						SetActorActive(A, False);
				}
				for (i = 0; i < ActivatedGroups.Length; ++i) {
					if (IsInGroup(A, ActivatedGroups[i]))
						SetActorActive(A, True);
				}
			}
		}
	}

	// update defense priorities
	foreach AllActors(class'ONSPowerNodeSpecial', Node) {
		Node.DefensePriority = Node.default.DefensePriority;
		for (i = 0; i < Node.PowerLinks.Length; ++i) {
			if (Node.PowerLinks[i].bFinalCore) {
				Node.DefensePriority += 4;
				break;
			}
		}
		if (Node.CountdownTime > 0) {
			Node.DefensePriority += 2;
			if (Node.bCountdownDamagesEnemyCore)
				Node.DefensePriority += 2;
		}
	}
}


/**
Deactivates the current link setup.
*/
function RemoveLinkSetup()
{
	local Actor A;
	local ONSPowerNodeSpecial Node;
	local ONSPowerCoreSpecial Core;
	local int i;
	local array<ONSPowerNodeSpecial.TAnnouncement> NoAnnouncements;

	// revert special node settings
	for (i = 0; i < PowernodeSettings.Length; ++i) {
		Node = PowernodeSettings[i].Node;
		if (Node != None) {
			Node.OwnerCore                  = None;
			Node.bIsStandalone              = Node.default.bIsStandalone;
			Node.bNeverShielded             = Node.default.bNeverShielded;
			Node.bNotShieldedIfIsolated     = Node.default.bNotShieldedIfIsolated;
			Node.bKeepVehiclesWhenDestroyed = Node.default.bKeepVehiclesWhenDestroyed;
			Node.MinPlayerCount             = Node.default.MinPlayerCount;
			Node.CountdownTime              = Node.default.CountdownTime;
			Node.bCountdownDamagesEnemyCore = Node.default.bCountdownDamagesEnemyCore;
			Node.bStopCountdownIfIsolated   = Node.default.bStopCountdownIfIsolated;
			Node.RealCompletedEvents[0]     = Node.RedCompletedEvent;
			Node.RealCompletedEvents[1]     = Node.BlueCompletedEvent;

			SetAnnouncements(Node.RealBuiltAnnouncements,          Node.BuiltAnnouncements,          NoAnnouncements);
			SetAnnouncements(Node.RealHalfTimeAnnouncements,       Node.HalfTimeAnnouncements,       NoAnnouncements);
			SetAnnouncements(Node.RealTenSecondsLeftAnnouncements, Node.TenSecondsLeftAnnouncements, NoAnnouncements);
			SetAnnouncements(Node.RealSuccessAnnouncements,        Node.SuccessAnnouncements,        NoAnnouncements);
			SetAnnouncements(Node.RealDestroyedAnnouncements,      Node.DestroyedAnnouncements,      NoAnnouncements);
		}
	}

	// revert to default forced close actors
	if (CloseActorsOverrides.Length > 0) {
		foreach AllActors(class'ONSPowerNodeSpecial', Node) {
			Node.RealForcedCloseActors = Node.ForcedCloseActors;
		}
		foreach AllActors(class'ONSPowerCoreSpecial', Core) {
			Core.RealForcedCloseActors = Core.ForcedCloseActors;
		}
	}

	// reactivate deactivated actors
	for (i = 0; i < DeactivatedActors.Length; ++i) {
		SetActorActive(DeactivatedActors[i], True);
	}

	// deactivate activated actors
	for (i = 0; i < ActivatedActors.Length; ++i) {
		SetActorActive(ActivatedActors[i], False);
	}

	// reactivate or deactivate actors in specified groups
	if (DeactivatedGroups.Length + ActivatedGroups.Length > 0) {
		foreach AllActors(class'Actor', A) {
			if (A.Group != 'None') {
				for (i = 0; i < DeactivatedGroups.Length; ++i) {
					if (IsInGroup(A, DeactivatedGroups[i]))
						SetActorActive(A, True);
				}
				for (i = 0; i < ActivatedGroups.Length; ++i) {
					if (IsInGroup(A, ActivatedGroups[i]))
						SetActorActive(A, False);
				}
			}
		}
	}

	// reset defense priorities
	foreach AllActors(class'ONSPowerNodeSpecial', Node) {
		Node.DefensePriority = Node.default.DefensePriority;
		for (i = 0; i < Node.PowerLinks.Length; ++i) {
			if (Node.PowerLinks[i].bFinalCore) {
				Node.DefensePriority += 4;
				break;
			}
		}
		if (Node.CountdownTime > 0) {
			Node.DefensePriority += 2;
			if (Node.bCountdownDamagesEnemyCore)
				Node.DefensePriority += 2;
		}
	}
}


/**
Returns whether the actor is in the specified group.
*/
static function bool IsInGroup(Actor A, name GroupName)
{
	return A != None && InStr(","$A.Group$",", ","$GroupName$",") != -1;
}


/**
Sets an actor active or inactive.
*/
function SetActorActive(Actor A, bool bActivate)
{
	local AntiPortalActor APA;
	local int i;

	if (A == None)
		return;

	//log(Eval(bActivate, "Enabling", "Disabling") @ A, Class.Name);

	if (ONSVehicleFactory(A) != None) {
		// Onslaught vehicle factory
		ONSVehicleFactory(A).bNeverActivate = !bActivate;
	}
	else if (ONSWithTranslocator(A) != None) {
		// Onslaught with translocator
		ONSWithTranslocator(A).bEnabled = bActivate;
	}
	else if (Triggers(A) != None) {
		if (bActivate) {
			A.Enable('Trigger');
			A.Enable('Untrigger');
			A.Enable('Touch');
		}
		else {
			A.Disable('Trigger');
			A.Disable('Untrigger');
			A.Disable('Touch');
		}
	}
	else if (Mover(A) != None) {
		// also toggle door/lift markers and associated antiportals
		A.bHidden = !bActivate;
		A.SetCollision(bActivate);
		if (Mover(A).MyMarker != None) {
			if (!bActivate && Door(Mover(A).MyMarker) != None) {
				Mover(A).MyMarker.bBlocked = False;
				Door(Mover(A).MyMarker).bDoorOpen = True;
			}
			else
				SetActorActive(Mover(A).MyMarker, bActivate);
		}
		if (bActivate && Mover(A).AntiPortalTag != '') {
			Mover(A).AntiPortals.Length = 0;
			foreach AllActors(class'AntiPortalActor', APA, Mover(A).AntiPortalTag) {
				Mover(A).AntiPortals[Mover(A).AntiPortals.Length] = APA;
			}
		}
		for (i = 0; i < Mover(A).AntiPortals.Length; ++i)
			SetActorActive(Mover(A).AntiPortals[i], bActivate);

		if (!bActivate)
			Mover(A).AntiPortals.Length = 0;
	}
	else if (AntiPortalActor(A) != None) {
		// ensure antiportal replicates its state
		if (A.RemoteRole == ROLE_None)
			A.RemoteRole = ROLE_DumbProxy;
		if (bActivate)
			A.SetDrawType(DT_AntiPortal);
		else
			A.SetDrawType(DT_None);
	}
	else if (NavigationPoint(A) != None) {
		// generic navpoint stuff
		A.bHidden = !bActivate || A.default.bHidden;
		NavigationPoint(A).bBlocked = !bActivate || NavigationPoint(A).default.bBlocked;
		A.SetCollision(bActivate);
	}
	else {
		// generic actor stuff, probably won't work for most things
		A.bHidden = !bActivate;
		A.SetCollision(bActivate);
	}
}


//=============================================================================
// Advanced severed status updates
//=============================================================================

/**
Ensures that standalone nodes are never treated as isolated.
*/
function UpdateSeveredNodes()
{
	local int i;

	if (Game == None)
		return;

	for (i = 0; i < Game.PowerCores.Length; i++) {
		if (Game.PowerCores[i].bSevered && ONSPowerNodeSpecial(Game.PowerCores[i]) != None && ONSPowerNodeSpecial(Game.PowerCores[i]).bIsStandalone)
			Game.Sever(Game.PowerCores[i], Game.PowerCores[i].DefenderTeamIndex);
	}
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     bAlwaysTick=True
}
