/******************************************************************************
ONSPowerCoreSpecial

Creation date: 2010-07-03 00:17
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSPowerCoreSpecial extends ONSPowerCore abstract;


//=============================================================================
// Properties
//=============================================================================

var() int CoreHealth;
var() bool bCoreBeamAlwaysUpright;

/**
A list of vehicle factories, turrets, playerstarts, teleporter pads, team
banners, node weapon lockers and other compatible actors, that should be
considered closest to this node even if other nodes are actually closer.
(You should use only special nodes/cores for this feature to work properly.)
*/
var() edfindable array<Actor> ForcedCloseActors;

/** Matching actors are added to the ForcedCloseActors list. */
var() array<name> ForcedCloseActorTags;


//=============================================================================
// Variables
//=============================================================================

var ONSPowerCoreEnergy PCEnergyEffect;
var ONSSpecialHudOverlay HudOverlay;
var array<Actor> RealForcedCloseActors;

var float LastVisiblityCheckTime;
var vector LastVisibilityCamLoc;
var bool bVisibilityCheckSuccess;


simulated function ONSPowerCore ClosestTo(Actor A)
{
	local float Distance, BestDistance;
	local ONSPowerCore C, Best;
	local array<Actor> NodeCloseActors;
	local int i;

	if (Vehicle(A) != None && Vehicle(A).ParentFactory != None)
		return ClosestTo(Vehicle(A).ParentFactory); // pick closest node for factory instead

	for (i = 0; i < RealForcedCloseActors.Length; ++i) {
		if (RealForcedCloseActors[i] == A)
			return Self; // force using that node
	}

	BestDistance = VSize(A.Location - Location);
	Best = Self;

	for (C = NextCore; C != Self && C != None; C = C.NextCore) {
		if (ONSPowerNodeSpecial(C) != None)
			NodeCloseActors = ONSPowerNodeSpecial(C).RealForcedCloseActors;
		else if (ONSPowerCoreSpecial(C) != None)
			NodeCloseActors = ONSPowerCoreSpecial(C).RealForcedCloseActors;
		else
			NodeCloseActors.Length = 0;

		for (i = 0; i < NodeCloseActors.Length; ++i) {
			if (NodeCloseActors[i] == A)
				return C; // force using that node
		}

		Distance = VSize(A.Location - C.Location);
		if (Distance < BestDistance) {
			BestDistance = Distance;
			Best = C;
		}
	}

	return Best;
}


/**
Build the forced close actors list.
*/
simulated event BeginPlay()
{
	local Actor A;
	local int i;

	// build the actual forced close actors list
	for (i = ForcedCloseActors.Length - 1; i >= 0; --i) {
		if (ForcedCloseActors[i] == None)
			ForcedCloseActors.Remove(i, 1);
	}
	for (i = 0; i < ForcedCloseActorTags.Length; ++i) {
		if (ForcedCloseActorTags[i] == '')
			continue;

		foreach AllActors(class'Actor', A, ForcedCloseActorTags[i]) {
			ForcedCloseActors[ForcedCloseActors.Length] = A;
		}
	}
	RealForcedCloseActors = ForcedCloseActors;

	Super.BeginPlay();
}


/**
Whether this node has a regular health bar.
*/
simulated function bool HasHealthBar()
{
	if (HudOverlay == None) {
		// set up hud overlay
		HudOverlay = class'ONSSpecialHudOverlay'.static.GetInstance(Level.GetLocalPlayerController().MyHud);
		HudOverlay.Node = Self;
	}
	// fallback to default algorithm if hud overlay setup fails
	return HudOverlay == None && Super.HasHealthBar();
}


/**
Whether this node needs special health bar handling.
*/
simulated function bool HasSpecialHealthBar()
{
	// must ensure this node successfully set up its reference to the hud overlay
	return HudOverlay != None && CoreStage != 255;
}


/**
Set the damage capacity as specified by the mapper.
*/
simulated function PreBeginPlay()
{
	DamageCapacity = CoreHealth;

	Super.PreBeginPlay();

	ShieldOffset = ShieldOffset >> Rotation;
}


/**
Scale the shield along with the core, as placed by the mapper.
*/
simulated event PostBeginPlay()
{
	Super.PostBeginPlay();

	if (Shield != None && (DrawScale != default.DrawScale || DrawScale3D != default.DrawScale3D))
		Shield.SetDrawScale3D(Shield.DrawScale3D * DrawScale3D * (DrawScale / default.DrawScale));
}


simulated function PowerCoreDestroyed()
{
	Super.PowerCoreDestroyed();

	if (PCEnergyEffect != None)
		PCEnergyEffect.Destroy();
}


simulated function CheckShield()
{
	local int i;

	UpdateLocationName();

	if (NodeBeamEffect != None) {
		NodeBeamEffect.bHidden = !bShowNodeBeams;

		if (CoreStage != 0 || NodeBeamEffect.IsA('ONSNodeBeamRedEffect') && DefenderTeamIndex == 1 || NodeBeamEffect.IsA('ONSNodeBeamBlueEffect') && DefenderTeamIndex == 0)
			NodeBeamEffect.Destroy();
	}
	if (PoweredBy(1 - DefenderTeamIndex)) {
		Shield.bHidden = true;
		Shield.SetCollision(false);

		if (Level.NetMode != NM_DedicatedServer && bShowNodeBeams && CoreStage == 0 && NodeBeamEffect == None) {
			if (DefenderTeamIndex == 0)
				NodeBeamEffect = Spawn(class'ONSNodeBeamRedEffect');
			else
				NodeBeamEffect = Spawn(class'ONSNodeBeamBlueEffect');

			if (!bCoreBeamAlwaysUpright) {
				for (i = 0; i < NodeBeamEffect.Emitters.Length; ++i)
					NodeBeamEffect.Emitters[i].CoordinateSystem = PTCS_Relative;
			}
		}
	}
	else if (CoreStage != 0 && CoreStage != 2) {
		Shield.bHidden = true;
		Shield.SetCollision(false);
		if (NodeBeamEffect != None)
			NodeBeamEffect.Destroy();
	}
	else {
		Shield.bHidden = false;
		Shield.SetCollision(true);
		Shield.SetTeam(DefenderTeamIndex);
		if (NodeBeamEffect != None)
			NodeBeamEffect.Destroy();
	}
	// (no need to copy the other stuff, it doesn't affect cores anyway)

	if (CoreStage == 0) {
		if (PCEnergyEffect != None && (PCEnergyEffect.IsA('ONSPowerCoreEnergyRed') && DefenderTeamIndex == 1 || PCEnergyEffect.IsA('ONSPowerCoreEnergyBlue') && DefenderTeamIndex == 0))
			PCEnergyEffect.Destroy();

		if (PCEnergyEffect == None) {
			if (DefenderTeamIndex == 0)
				PCEnergyEffect = Spawn(class'ONSPowerCoreEnergyRed');
			else
				PCEnergyEffect = Spawn(class'ONSPowerCoreEnergyBlue');
		}
	}
	else if (PCEnergyEffect != None)
		PCEnergyEffect.Destroy();
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     CoreHealth=4500
     ShieldClass=Class'OnslaughtSpecials2.ONSSpecialPowerCoreShield'
     SurfaceType=EST_Metal
}
