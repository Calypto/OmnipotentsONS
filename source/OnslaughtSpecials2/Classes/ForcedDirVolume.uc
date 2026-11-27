/******************************************************************************
ForcedDirVolume

Creation date: 2010-07-09 22:08
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ForcedDirVolume extends PhysicsVolume;


//=============================================================================
// Properties
//=============================================================================

/** Affected vehicle type. */
var() class<ONSVehicle> TypeToForce;

/** Whether vehicle drivers must stay in their vehicle until it left the volume again. */
var() bool bDenyExit;

/** Whether guided Redeemer missiles should be ignored. */
var() bool bDontBlockRedeemers;

/** The amount of push applied to vehicles and redeemer missiles. */
var() float VehiclePushMag;

/** The direction to push vehicles and redeemers. */
var() vector VehiclePushDir;


//=============================================================================
// Variables
//=============================================================================

var array<Actor> AffectedActors;


simulated event PostBeginPlay()
{
	Super.PostBeginPlay();
	
	if (VehiclePushDir == vect(0,0,0))
		VehiclePushDir = vector(Rotation);
	else
		VehiclePushDir = Normal(VehiclePushDir);
	
	if (AffectedActors.Length == 0)
		Disable('Tick');
}

simulated event Touch(Actor Other)
{
	local ONSVehicle V;
	
	V = ONSVehicle(Other);
	if (V != None && ClassIsChildOf(V.Class, TypeToForce)) {
		AffectedActors[AffectedActors.Length] = V;
		if (bDenyExit)
			V.bDriverCannotLeaveVehicle = True;
		Enable('Tick');
	}
	else if (!bDontBlockRedeemers && RedeemerWarhead(Other) != None) {
		AffectedActors[AffectedActors.Length] = RedeemerWarhead(Other);
		Enable('Tick');
	}
	// TODO: block spectators?
	
	Super.Touch(Other);
}

simulated event UnTouch(Actor Other)
{
	local ONSVehicle V;
	local ForcedDirVolume OtherVolume;
	local bool bInAnotherVolume;
	local int i;
	
	Super.UnTouch(Other);
	
	V = ONSVehicle(Other);
	if (V != None && ClassIsChildOf(V.Class, TypeToForce)) {
		for (i = AffectedActors.Length - 1; i >= 0; --i) {
			if (AffectedActors[i] == V)
				AffectedActors.Remove(i, 1);
		}
		if (bDenyExit) {
			foreach V.TouchingActors(class'ForcedDirVolume', OtherVolume) {
				if (OtherVolume != Self && OtherVolume.bDenyExit) {
					bInAnotherVolume = True;
					break;
				}
			}
			if (!bInAnotherVolume)
				V.bDriverCannotLeaveVehicle = V.default.bDriverCannotLeaveVehicle;
		}
	}
	else if (!bDontBlockRedeemers && RedeemerWarhead(Other) != None) {
		for (i = AffectedActors.Length - 1; i >= 0; --i) {
			if (AffectedActors[i] == Other)
				AffectedActors.Remove(i, 1);
		}
	}
	if (AffectedActors.Length == 0)
		Disable('Tick');
}

simulated event Tick(float DeltaTime)
{
	local float PushMag;
	local int i;
	
	// push back vehicles
	for (i = 0; i < AffectedActors.Length; ++i) {
		if (RedeemerWarhead(AffectedActors[i]) != None || Pawn(AffectedActors[i]) != None && Pawn(AffectedActors[i]).Health > 0) {
			if (Vehicle(AffectedActors[i]) != None) {
				Vehicle(AffectedActors[i]).Throttle = 0;
				Vehicle(AffectedActors[i]).Steering = 0;
				Vehicle(AffectedActors[i]).Rise = 0;
			}
			PushMag = FMax(-FMin(AffectedActors[i].Velocity dot VehiclePushDir, AffectedActors[i].Acceleration dot VehiclePushDir), VehiclePushMag);
			if (AffectedActors[i].Physics == PHYS_Karma)
				AffectedActors[i].KAddImpulse(PushMag * VehiclePushDir * DeltaTime * 100 * AffectedActors[i].KGetMass(), vect(0,0,0));
			else if (AffectedActors[i].Physics != PHYS_None && AffectedActors[i].Physics != PHYS_Rotating) {
				AffectedActors[i].Acceleration = VehiclePushMag * VehiclePushDir;
				AffectedActors[i].Velocity += PushMag * VehiclePushDir * DeltaTime;
			}
		}
	}
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     TypeToForce=Class'Onslaught.ONSVehicle'
     VehiclePushMag=4000.000000
     bStatic=False
     bOnlyAffectPawns=True
     bMovable=False
}
