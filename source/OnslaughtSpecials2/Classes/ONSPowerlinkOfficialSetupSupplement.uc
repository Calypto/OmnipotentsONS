/******************************************************************************
ONSPowerlinkOfficialSetupSupplement

Creation date: 2010-08-14 16:40
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSPowerlinkOfficialSetupSupplement extends Actor dependson(ONSPowerNodeSpecial) placeable hidecategories(Force,Collision,Sound,Lighting,LightColor,Karma);


//=============================================================================
// Structs
//=============================================================================

/** Information about a single power node. */
struct TPowernodeSettings
{
	/** The power node to apply these settings to. */
	var() edfindable ONSPowerNodeSpecial Node;

	/**
	The power core of the team initially owning this node.
	(This doesn't receive any further checks, so you could create isolated
	nodes that will die soon after the match started.)
	*/
	var() edfindable ONSPowerCore OwnerCore;

	/**
	Whether the node should stay active even if it's not connected to the main
	power network. If this is applied to a networked node, the node can always
	be captured and attacked by both teams and will power other connected nodes
	even without a direct link from any power core.
	*/
	var() bool bIsStandalone;

	/** Whether the node can always be attacked by the enemy team. */
	var() bool bNeverShielded;

	/** Whether the node becomes attackable when it gets isolated. */
	var() bool bNotShieldedIfIsolated;

	/** Whether nearby vehicles should stay around if the node is destroyed. */
	var() bool bKeepVehiclesWhenDestroyed;

	/**
	The minimum player count required to activate this power node.
	The node will be disabled and potentially removed from the
	network if less players are in the game.
	*/
	var() byte MinPlayerCount;

	/** AI hint that a successful countdown will damage the enemy team's power core. */
	var() bool bCountdownDamagesEnemyCore;

	/** Event to trigger when the red team completes the countdown. */
	var() name RedCompletedEvent;
	/** Event to trigger when the blue team completes the countdown. */
	var() name BlueCompletedEvent;

	/** How long the node must be held for the countdown to complete. */
	var() byte CountdownTime;

	/** Should the countdown stop if the node is isolated while not standalone? */
	var() bool bStopCountdownIfIsolated;

	/** Announcement to play when the node has finished construction. */
	var() array<ONSPowerNodeSpecial.TAnnouncement> BuiltAnnouncements;
	/** Announcement to play when half of the node's countdown time has passed. */
	var() array<ONSPowerNodeSpecial.TAnnouncement> HalfTimeAnnouncements;
	/** Announcement to play when only ten seconds of the countdown time are left. */
	var() array<ONSPowerNodeSpecial.TAnnouncement> TenSecondsLeftAnnouncements;
	/** Announcement to play when the countdown has completed. */
	var() array<ONSPowerNodeSpecial.TAnnouncement> SuccessAnnouncements;
	/** Announcement to play when the node was destroyed before the countdown completed. */
	var() array<ONSPowerNodeSpecial.TAnnouncement> DestroyedAnnouncements;
};

/** Close actors override for a single actor in the map. */
struct TCloseActorsOverride
{
	/** The actor to associate with a different node or core. */
	var() edfindable Actor Actor;

	/**
	The node or core to associate the actor with.
	Only works with special cores and nodes, including countdown nodes.
	*/
	var() edfindable ONSPowerCore ClosestNode;
};


//=============================================================================
// Properties
//=============================================================================

/** The link setup name these options apply to. */
var(LinkSetup) string SetupName;

/** Additional information about nodes in this link setup. */
var(LinkSetup) array<TPowernodeSettings> PowernodeSettings;

/** Override settings for forced close actors. */
var(LinkSetup) array<TCloseActorsOverride> CloseActorsOverrides;

/** Actors that should be deactivated in this link setup. */
var(LinkSetup) edfindable array<Actor> DeactivatedActors;

/** Actor groups that should be deactivated in this link setup. */
var(LinkSetup) array<name> DeactivatedGroups;

/** Actors that should be activated in this link setup. */
var(LinkSetup) edfindable array<Actor> ActivatedActors;

/** Actor groups that should be activated in this link setup. */
var(LinkSetup) array<name> ActivatedGroups;


//=============================================================================
// Initialization
//=============================================================================

/**
Remove invalid entries.
*/
simulated function PreBeginPlay()
{
	local int i;

	Super.PreBeginPlay();

	for (i = PowernodeSettings.Length - 1; i >= 0; --i) {
		if (PowernodeSettings[i].Node == None)
			PowernodeSettings.Remove(i, 1);
	}

	for (i = CloseActorsOverrides.Length - 1; i >= 0; --i) {
		if (CloseActorsOverrides[i].Actor == None)
			CloseActorsOverrides.Remove(i, 1);
	}

	for (i = DeactivatedActors.Length - 1; i >= 0; --i) {
		if (DeactivatedActors[i] == None)
			DeactivatedActors.Remove(i, 1);
	}

	for (i = DeactivatedGroups.Length - 1; i >= 0; --i) {
		if (DeactivatedGroups[i] == '')
			DeactivatedGroups.Remove(i, 1);
	}

	for (i = ActivatedActors.Length - 1; i >= 0; --i) {
		if (ActivatedActors[i] == None)
			ActivatedActors.Remove(i, 1);
	}

	for (i = ActivatedGroups.Length - 1; i >= 0; --i) {
		if (ActivatedGroups[i] == '')
			ActivatedGroups.Remove(i, 1);
	}
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     bStatic=True
     bHidden=True
     RemoteRole=ROLE_None
     DrawScale=3.000000
}
