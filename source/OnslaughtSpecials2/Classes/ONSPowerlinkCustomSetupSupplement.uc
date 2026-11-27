/******************************************************************************
ONSPowerlinkCustomSetupSupplement

Creation date: 2010-08-15 16:27
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSPowerlinkCustomSetupSupplement extends Object dependson(ONSPowerlinkOfficialSetupSupplement) perobjectconfig;


//=============================================================================
// Structs
//=============================================================================

/** Information about a single power node. */
struct TPowernodeSettings
{
	/** Name of the power node to apply these settings to. */
	var name Node;

	/**
	Name of the power core of the team initially owning this node.
	(This doesn't receive any further checks, so you could create isolated
	nodes that will die soon after the match started.)
	*/
	var name OwnerCore;

	/**
	Whether the node should stay active even if it's not connected to the main
	power network. If this is applied to a networked node, the node can always
	be captured and attacked by both teams and will power other connected nodes
	even without a direct link from any power core.
	*/
	var bool bIsStandalone;

	/** Whether the node can always be attacked by the enemy team. */
	var bool bNeverShielded;

	/** Whether the node becomes attackable when it gets isolated. */
	var bool bNotShieldedIfIsolated;

	/** Whether nearby vehicles should stay around if the node is destroyed. */
	var bool bKeepVehiclesWhenDestroyed;

	/**
	The minimum player count required to activate this power node.
	The node will be disabled and potentially removed from the
	network if less players are in the game.
	*/
	var byte MinPlayerCount;

	/** AI hint that a successful countdown will damage the enemy team's power core. */
	var bool bCountdownDamagesEnemyCore;

	/** Event to trigger when the red team completes the countdown. */
	var name RedCompletedEvent;
	/** Event to trigger when the blue team completes the countdown. */
	var name BlueCompletedEvent;

	/** How long the node must be held for the countdown to complete. */
	var byte CountdownTime;

	/** Should the countdown stop if the node is isolated while not standalone? */
	var bool bStopCountdownIfIsolated;

	/** Announcement to play when the node has finished construction. */
	var array<ONSPowerNodeSpecial.TAnnouncement> BuiltAnnouncements;
	/** Announcement to play when half of the node's countdown time has passed. */
	var array<ONSPowerNodeSpecial.TAnnouncement> HalfTimeAnnouncements;
	/** Announcement to play when only ten seconds of the countdown time are left. */
	var array<ONSPowerNodeSpecial.TAnnouncement> TenSecondsLeftAnnouncements;
	/** Announcement to play when the countdown has completed. */
	var array<ONSPowerNodeSpecial.TAnnouncement> SuccessAnnouncements;
	/** Announcement to play when the node was destroyed before the countdown completed. */
	var array<ONSPowerNodeSpecial.TAnnouncement> DestroyedAnnouncements;
};

/** Close actors override for a single actor in the map. */
struct TCloseActorsOverride
{
	/** The actor to associate with a different node or core. */
	var name Actor;

	/**
	The node or core to associate the actor with.
	Only works with special cores and nodes, including countdown nodes.
	*/
	var name ClosestNode;
};


//=============================================================================
// Configuration
//=============================================================================

/** Additional information about nodes in this link setup. */
var config array<TPowernodeSettings> PowernodeSettings;

/** Override settings for forced close actors. */
var config array<TCloseActorsOverride> CloseActorsOverrides;

/** Names of actors that should be deactivated in this link setup. */
var config array<name> DeactivatedActors;

/** Actor groups that should be deactivated in this link setup. */
var config array<name> DeactivatedGroups;

/** Names of actors that should be activated in this link setup. */
var config array<name> ActivatedActors;

/** Actor groups that should be activated in this link setup. */
var config array<name> ActivatedGroups;


//=============================================================================
// Variables
//=============================================================================

var transient bool bInitialized;
var transient array<ONSPowerlinkOfficialSetupSupplement.TPowernodeSettings> ParsedPowernodeSettings;
var transient array<ONSPowerlinkOfficialSetupSupplement.TCloseActorsOverride> ParsedCloseActorsOverrides;
var transient array<Actor> ParsedDeactivatedActors, ParsedActivatedActors;


/**
Initialize the power node settings and (de)activated actors lists.
*/
function InitializeFor(LevelInfo Level)
{
	local int i, j;
	local Actor A;

	ParsedPowernodeSettings.Length = 0;
	for (i = 0; i < PowernodeSettings.Length; ++i) {
		A = FindActor(Level, PowernodeSettings[i].Node, class'ONSPowerNodeSpecial');
		if (ONSPowerNodeSpecial(A) == None) {
			j = ParsedPowernodeSettings.Length;
			ParsedPowernodeSettings.Length = j + 1;
			ParsedPowernodeSettings[j].Node                        = ONSPowerNodeSpecial(A);
			ParsedPowernodeSettings[j].OwnerCore                   = ONSPowerCore(FindActor(Level, PowernodeSettings[i].OwnerCore, class'ONSPowerCore'));
			ParsedPowernodeSettings[j].bIsStandalone               = PowernodeSettings[i].bIsStandalone;
			ParsedPowernodeSettings[j].bNeverShielded              = PowernodeSettings[i].bNeverShielded;
			ParsedPowernodeSettings[j].bNotShieldedIfIsolated      = PowernodeSettings[i].bNotShieldedIfIsolated;
			ParsedPowernodeSettings[j].bKeepVehiclesWhenDestroyed  = PowernodeSettings[i].bKeepVehiclesWhenDestroyed;
			ParsedPowernodeSettings[j].MinPlayerCount              = PowernodeSettings[i].MinPlayerCount;
			ParsedPowernodeSettings[j].bCountdownDamagesEnemyCore  = PowernodeSettings[i].bCountdownDamagesEnemyCore;
			ParsedPowernodeSettings[j].RedCompletedEvent           = PowernodeSettings[i].RedCompletedEvent;
			ParsedPowernodeSettings[j].BlueCompletedEvent          = PowernodeSettings[i].BlueCompletedEvent;
			ParsedPowernodeSettings[j].CountdownTime               = PowernodeSettings[i].CountdownTime;
			ParsedPowernodeSettings[j].bStopCountdownIfIsolated    = PowernodeSettings[i].bStopCountdownIfIsolated;
			ParsedPowernodeSettings[j].BuiltAnnouncements          = PowernodeSettings[i].BuiltAnnouncements;
			ParsedPowernodeSettings[j].HalfTimeAnnouncements       = PowernodeSettings[i].HalfTimeAnnouncements;
			ParsedPowernodeSettings[j].TenSecondsLeftAnnouncements = PowernodeSettings[i].TenSecondsLeftAnnouncements;
			ParsedPowernodeSettings[j].SuccessAnnouncements        = PowernodeSettings[i].SuccessAnnouncements;
			ParsedPowernodeSettings[j].DestroyedAnnouncements      = PowernodeSettings[i].DestroyedAnnouncements;
		}
	}

	ParsedCloseActorsOverrides.Length = 0;
	for (i = 0; i < CloseActorsOverrides.Length; ++i) {
		A = FindActor(Level, CloseActorsOverrides[i].Actor);
		if (A != None) {
			j = ParsedCloseActorsOverrides.Length;
			ParsedCloseActorsOverrides.Length = j + 1;
			ParsedCloseActorsOverrides[j].Actor       = A;
			ParsedCloseActorsOverrides[j].ClosestNode = ONSPowerCore(FindActor(Level, CloseActorsOverrides[i].ClosestNode, class'ONSPowerCore'));
		}
	}

	ParsedDeactivatedActors.Length = 0;
	for (i = 0; i < DeactivatedActors.Length; ++i) {
		A = FindActor(Level, DeactivatedActors[i]);
		if (A != None) {
			ParsedDeactivatedActors[ParsedDeactivatedActors.Length] = A;
		}
	}

	ParsedActivatedActors.Length = 0;
	for (i = 0; i < ActivatedActors.Length; ++i) {
		A = FindActor(Level, ActivatedActors[i]);
		if (A != None) {
			ParsedActivatedActors[ParsedActivatedActors.Length] = A;
		}
	}

	bInitialized = True;
}


static function Actor FindActor(LevelInfo Level, name ActorName, optional class<Actor> ActorType)
{
	if (ActorName == '' || Level == None)
		return None;

	if (ActorType == None)
		ActorType = class'Actor';

	return Actor(Level.FindObject(Level $ "." $ ActorName, ActorType));
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
}
