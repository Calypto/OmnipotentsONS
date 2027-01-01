//=============================================================================
// OnsCClient -- everything the clients need to know, in one actor.
// The server has a single one of these for all players, so the whole mutator takes one network
// channel per connection however many players there are. The trees and wreaths (OnsCCatcher), Santa
// hats, bags, heads and candy canes are all made by each client for itself.
// It is only compared and sent when the server changes one of its variables.
//=============================================================================
class OnsCClient extends ReplicationInfo;

// Options, set once by OnsChristmasOmni.
var bool  bTrees, bHats, bBags, bTeamColoredBags, bCandyCanes;
var bool  bLogMessages;		// !bDisableLogMessages, so the default costs no bandwidth
var byte  MaxBagHeads, InitialBagHeads;
var float EmptyBagWidth, EmptyBagDepth;

// Tree colors: TreeUpdates changes whenever the clients should set them again.
var bool  bTreesSwapped;
var byte  TreeUpdates;

// Heads in the bags: ( PlayerID + 1 ) << 8 | heads. 0: never used, and so are all slots after it.
// A player who isn't in here has InitialBagHeads.
const MAX_SLOTS = 64;
var int   HeadSlots[MAX_SLOTS];

// Local
struct WearerInfo
{
	var UnrealPawn P;
	var OnsChristmasHat Hat;
	var OnsCBag Bag;
};
var array<WearerInfo> Wearers;
var bool  bHeadsChanged;
var byte  LastTreeUpdates;
var OnsCCatcher Catcher;
var bool  bCanesPlaced;

replication
{
	reliable if ( Role == ROLE_Authority )
		bTrees, bHats, bBags, bTeamColoredBags, bCandyCanes, bLogMessages, MaxBagHeads, InitialBagHeads,
		EmptyBagWidth, EmptyBagDepth, bTreesSwapped, TreeUpdates, HeadSlots;
}

simulated event PostNetBeginPlay()
{
	// Also runs on a listen server and in a standalone game, for the local view.
	if ( Level.NetMode != NM_DedicatedServer )
		SetTimer(0.1, true);
}

simulated event PostNetReceive()
{
	bHeadsChanged = True;
}

//------------------------------------------------------------------------------------------------
// Server

final function UpdateTrees(bool bSwap)
{
	bTreesSwapped = bSwap;
	TreeUpdates++;
	NetUpdateTime = Level.TimeSeconds - 1;	// send now
}

final function AddHead(int PlayerID)
{
	local int i;

	i = FindSlot(PlayerID);
	if ( i >= 0 )
	{
		if ( ( HeadSlots[i] & 255 ) >= MaxBagHeads )
			return;
		HeadSlots[i]++;
	}
	else
	{
		if ( InitialBagHeads >= MaxBagHeads )
			return;
		i = FreeSlot();
		if ( i < 0 )
			return;
		HeadSlots[i] = ( ( PlayerID + 1 ) << 8 ) + InitialBagHeads + 1;
	}
	bHeadsChanged = True;
	NetUpdateTime = Level.TimeSeconds - 1;
}

// New life, new bag.
final function ResetHeads(int PlayerID)
{
	local int i;

	i = FindSlot(PlayerID);
	if ( i < 0 || ( HeadSlots[i] & 255 ) == InitialBagHeads )
		return;
	HeadSlots[i] = ( ( PlayerID + 1 ) << 8 ) + InitialBagHeads;
	bHeadsChanged = True;
	NetUpdateTime = Level.TimeSeconds - 1;
}

final function int FreeSlot()
{
	local int i;

	for ( i = 0; i < MAX_SLOTS; i++ )
		if ( HeadSlots[i] == 0 )
			return i;
	// All used at some point this map: take one from a player who left.
	for ( i = 0; i < MAX_SLOTS; i++ )
		if ( Level.Game.GameReplicationInfo.FindPlayerByID( ( HeadSlots[i] >> 8 ) - 1 ) == None )
			return i;
	return -1;
}

//------------------------------------------------------------------------------------------------
// Client (and local player of a listen server or standalone game)

simulated final function int FindSlot(int PlayerID)
{
	local int i;

	PlayerID++;
	for ( i = 0; i < MAX_SLOTS && HeadSlots[i] != 0; i++ )
		if ( ( HeadSlots[i] >> 8 ) == PlayerID )
			return i;
	return -1;
}

simulated final function UpdateBagHeads(OnsCBag Bag)
{
	local int i;

	i = FindSlot(Bag.PlayerID);
	if ( i >= 0 )
		i = HeadSlots[i] & 255;
	else
		i = InitialBagHeads;
	if ( i != Bag.Heads )
		Bag.SetHeads(i, MaxBagHeads, EmptyBagWidth, EmptyBagDepth);
}

simulated function Timer()
{
	if ( bTrees )
	{
		if ( Catcher == None )
		{
			// The catcher needs the local player, who may arrive after this actor.
			if ( Level.GetLocalPlayerController() != None )
			{
				Catcher = Spawn(class'OnsCCatcher');
				if ( bLogMessages && Catcher != None )
					Catcher.LogBanner();
				LastTreeUpdates = TreeUpdates - 1;
			}
		}
		if ( Catcher != None && LastTreeUpdates != TreeUpdates )
		{
			LastTreeUpdates = TreeUpdates;
			Catcher.UpdateTrees(bTreesSwapped, 0);
		}
	}
	if ( bCandyCanes && !bCanesPlaced )
		PlaceCandyCanes();
	if ( bHats || bBags )
		UpdateWearers();
}

// Weapon lockers are bStatic: they come with the map and can't be spawned or destroyed, so every
// client already has them all and once is enough. (AllActors: DynamicActors skips static actors.)
simulated final function PlaceCandyCanes()
{
	local WeaponLocker L;

	bCanesPlaced = True;
	foreach AllActors(class'WeaponLocker', L)
		if ( L.bStatic )	// not the copies that some mutators (UT2004RPG) put on top of them
			Spawn(class'OnsCCandyCane',,, L.Location, L.Rotation);
}

simulated final function UpdateWearers()
{
	local int i, n, NumWithPRI, NumPawns;
	local bool bNewHeads;
	local UnrealPawn P;
	local xPawn XP;
	local OnsChristmasHat Hat;
	local OnsCBag Bag;

	bNewHeads = bHeadsChanged;
	bHeadsChanged = False;

	for ( i = Wearers.Length - 1; i >= 0; i-- )
	{
		P = Wearers[i].P;
		Hat = Wearers[i].Hat;
		Bag = Wearers[i].Bag;

		if ( P == None )	// destroyed (see OnsCWearable.BaseChange) or out of relevance
		{
			if ( Hat != None && !Hat.bFlying )
				Hat.Destroy();
			if ( Bag != None && !Bag.bFlying )
				Bag.Destroy();
			Wearers.Remove(i, 1);
			continue;
		}
		if ( P.Health <= 0 || P.bTearOff )	// dead
		{
			if ( Hat != None && !Hat.bFlying )
				Hat.FlyOff(P);
			if ( Bag != None && !Bag.bFlying )
				Bag.FlyOff(P);
			Wearers.Remove(i, 1);
			continue;
		}

		if ( Hat != None && Hat.bHidden != P.bHidden )	// driver hidden in a vehicle
			Hat.bHidden = P.bHidden;

		if ( Bag != None )
		{
			if ( Bag.bHidden != P.bHidden )
				Bag.bHidden = P.bHidden;
			if ( bNewHeads )
				UpdateBagHeads(Bag);
			XP = xPawn(P);
			if ( XP != None && XP.bInvis != Bag.bInvis )
				Bag.SetInvis(XP.bInvis);
		}

		if ( P.PlayerReplicationInfo != None )
		{
			NumWithPRI++;
			// The team can arrive later than the pawn.
			if ( bTeamColoredBags && Bag != None && P.PlayerReplicationInfo.Team != None
				&& P.PlayerReplicationInfo.Team.TeamIndex != Bag.TeamSkin )
				Bag.SetTeamSkin(P.PlayerReplicationInfo.Team.TeamIndex);
		}
	}

	// Players and bots who aren't wearing anything yet (no PRI: monsters, drivers, or not
	// replicated yet). Usually there are none, so count before looking them up.
	foreach DynamicActors(class'UnrealPawn', P)
		if ( P.PlayerReplicationInfo != None && P.Health > 0 && !P.bTearOff )
			NumPawns++;
	if ( NumPawns == NumWithPRI )
		return;

	n = Wearers.Length;
	foreach DynamicActors(class'UnrealPawn', P)
	{
		if ( P.PlayerReplicationInfo == None || P.Health <= 0 || P.bTearOff )
			continue;
		for ( i = 0; i < n; i++ )
			if ( Wearers[i].P == P )
				break;
		if ( i < n )
			continue;

		Hat = None;
		Bag = None;
		if ( bHats )
		{
			Hat = Spawn(class'OnsChristmasHat', P,, P.Location, P.Rotation);
			if ( Hat != None )
			{
				Hat.AttachTo(P);
				Hat.bHidden = P.bHidden;
			}
		}
		if ( bBags )
		{
			Bag = Spawn(class'OnsCBag', P,, P.Location, P.Rotation);
			if ( Bag != None )
			{
				Bag.PlayerID = P.PlayerReplicationInfo.PlayerID;
				Bag.Heads = -1;		// so UpdateBagHeads sets the size
				UpdateBagHeads(Bag);
				Bag.AttachTo(P);
				Bag.bHidden = P.bHidden;
			}
		}
		i = Wearers.Length;
		Wearers.Length = i + 1;
		Wearers[i].P = P;
		Wearers[i].Hat = Hat;
		Wearers[i].Bag = Bag;
	}
}

simulated event Destroyed()
{
	local int i;

	for ( i = 0; i < Wearers.Length; i++ )
	{
		if ( Wearers[i].Hat != None )
			Wearers[i].Hat.Destroy();
		if ( Wearers[i].Bag != None )
			Wearers[i].Bag.Destroy();
	}
	Wearers.Length = 0;
	Super.Destroyed();
}

defaultproperties
{
     bSkipActorPropertyReplication=True
     bNetNotify=True
     NetUpdateFrequency=1.000000
     NetPriority=3.000000
}
