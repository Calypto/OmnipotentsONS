/******************************************************************************
NodeWeaponLocker

Creation date: 2010-07-10 20:06
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class NodeWeaponLocker extends WeaponLocker;


//=============================================================================
// Properties
//=============================================================================

var() bool bNeutralIfNodeDisabled;


//=============================================================================
// Variables
//=============================================================================

var byte Team, LastTeam;
var LockerWeapon LockerWeapons;
var ONSPowerCore ClosestNode;


//=============================================================================
// Replication
//=============================================================================

replication
{
	reliable if (bNetDirty)
		Team;
}


simulated function SpawnLockerWeapon()
{
	local rotator WeaponDir;
	local class<UTWeaponPickup> P;
	local int i;
	local float Interval;

	if (Level.NetMode == NM_DedicatedServer || Level.DetailMode == DM_Low)
		return;

	LockerWeapons = Spawn(class'LockerWeapon');
	Interval = 65536.0 / Weapons.Length;

	for (i = 0; i < 8; i++) {
		if (i >= Weapons.Length) {
			LockerWeapons.Emitters[i].Disabled = true;
		}
		else {
			P = class<UTWeaponPickup>(Weapons[i].WeaponClass.Default.PickupClass);
			if (P == None || P.Default.StaticMesh == None) {
				LockerWeapons.Emitters[i].Disabled = true;
			}
			else {
				MeshEmitter(LockerWeapons.Emitters[i]).StaticMesh = P.Default.StaticMesh;
				LockerWeapons.Emitters[i].StartLocationOffset = P.default.LockerOffset * vector(WeaponDir);
				WeaponDir.Yaw += Interval;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSpinRange.X.Min = P.Default.Standup.X;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSpinRange.X.Max = P.Default.Standup.X;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSpinRange.Y.Min = P.Default.Standup.Y;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSpinRange.Y.Max = P.Default.Standup.Y;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSpinRange.Z.Min = P.Default.Standup.Z;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSpinRange.Z.Max = P.Default.Standup.Z;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSizeRange.X.Min = 0.9 * P.default.DrawScale;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSizeRange.X.Max = 0.9 * P.default.DrawScale;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSizeRange.Y.Min = 0.9 * P.default.DrawScale;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSizeRange.Y.Max = 0.9 * P.default.DrawScale;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSizeRange.Z.Min = 0.9 * P.default.DrawScale;
				MeshEmitter(LockerWeapons.Emitters[i]).StartSizeRange.Z.Max = 0.9 * P.default.DrawScale;
			}
		}
	}
}


simulated function PostNetBeginPlay()
{
	local int i;

	if (Role == ROLE_Authority) {
		// find closest power node or core
		foreach AllActors(class'ONSPowerCore', ClosestNode) {
			ClosestNode = ClosestNode.ClosestTo(Self);
			if (ClosestNode != None)
				break;
		}
		if (ClosestNode != None) {
			// hook into serverside update via NotifyUpdateLinks delegate
			NotifyUpdateLinks = ClosestNode.NotifyUpdateLinks;
			ClosestNode.NotifyUpdateLinks = NotifyUpdateLinksHook;
		}
		UpdateTeam();
	}
	Super(Pickup).PostNetBeginPlay();

	MaxDesireability = 0;

	if (bHidden)
		return;

	for (i = 0; i < Weapons.Length; i++)
		MaxDesireability += Weapons[i].WeaponClass.default.AIRating;
	SpawnLockerWeapon();

	if (Level.NetMode != NM_DedicatedServer) {
		Effect = Spawn(class'NodeWeaponLockerEffect', Self,, Location, Rotation);
	}
	UpdateTeamEffect();

}

delegate NotifyUpdateLinks();
function NotifyUpdateLinksHook()
{
	NotifyUpdateLinks();
	UpdateTeam();
	UpdateTeamEffect();
}

function UpdateTeam()
{
	if (ClosestNode != None && (ClosestNode.CoreStage == 0 || Team < 2 && ClosestNode.CoreStage == 1)) {
		// stay enabled during the destroyed stage if the node wasn't under construction
		if (ClosestNode.CoreStage == 0)
			Team = ClosestNode.DefenderTeamIndex;
	}
	else if (bNeutralIfNodeDisabled)
		Team = 255;
	else
		Team = 254;

	NetUpdateTime = Level.TimeSeconds - 1;
}


simulated function PostNetReceive()
{
	UpdateTeamEffect();
	Super.PostNetReceive();
}

simulated function UpdateTeamEffect()
{
	if (LastTeam == Team)
		return;
	LastTeam = Team;

	if (Effect != None) {
		if (NodeWeaponLockerEffect(Effect) != None)
			NodeWeaponLockerEffect(Effect).SetTeam(Team);
		if (Team < 2 || Team == 255) {
			if (NodeWeaponLockerEffect(Effect) != None)
				NodeWeaponLockerEffect(Effect).TurnOn();
			else
				Effect.Timer();
		}
		else
			Effect.TurnOff(0); // turn off indefinitely
	}

	CheckTouching();
}


/**
Only interesting if neutral or on same team.
*/
function float BotDesireability(Pawn Bot)
{
	if (Team < 2 && Bot != None && Bot.GetTeamNum() == Team || Team == 255)
		return Super.BotDesireability(Bot);

	return 0;
}


simulated function CheckTouching();


auto state LockerPickup
{
	simulated function bool ValidTouch(Actor Other)
	{
		if (Team < 2 && Pawn(Other) != None && Pawn(Other).GetTeamNum() == Team || Team == 255)
			return Super.ValidTouch(Other);

		return false;
	}

	simulated function CheckTouching()
	{
		local Pawn P;

		foreach TouchingActors(class'Pawn', P) {
			Touch(P);
		}
	}
}


State Disabled
{
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     Team=253
     LastTeam=253
     bNetNotify=True
}
