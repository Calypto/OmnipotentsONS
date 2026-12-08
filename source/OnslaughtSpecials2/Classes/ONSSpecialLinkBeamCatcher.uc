/******************************************************************************
ONSSpecialLinkBeamCatcher

Creation date: 2010-07-03 23:48
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialLinkBeamCatcher extends Vehicle notplaceable cacheexempt;


/** The associated power node. */
var ONSPowerNode PowerNode;


replication
{
	reliable if (bNetInitial && Role == ROLE_Authority)
		PowerNode;
}


function PreBeginPlay()
{
	PowerNode = ONSPowerNode(Owner);
}


simulated function bool TeamLink(int TeamNum)
{
	return PowerNode != None && PowerNode.TeamLink(TeamNum);
}


function TakeDamage(int Damage, Pawn InstigatedBy, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	local ONSPowerNodeSpecial Node;

	Node = ONSPowerNodeSpecial(PowerNode);
	if (Node != None) {
		// sphere damage adds to base damage, as on stock nodes
		Node.bSkipDuplicateCheck = True;
		Node.TakeDamage(Damage, InstigatedBy, HitLocation, Momentum, DamageType);
		Node.bSkipDuplicateCheck = False;
	}
	else if (PowerNode != None)
		PowerNode.TakeDamage(Damage, InstigatedBy, HitLocation, Momentum, DamageType);
}


function bool HealDamage(int Amount, Controller Healer, class<DamageType> DamageType)
{
	local float UnscaledAmount;
	
	if (PowerNode != None) {
		UnscaledAmount = Amount;
		if (Healer != None && Healer.Pawn != None) {
			UnscaledAmount /= Healer.Pawn.DamageScaling;
			if (Healer.Pawn.HasUDamage())
				UnscaledAmount *= 0.5;
		}
		return PowerNode.HealDamage(Round(UnscaledAmount), Healer, DamageType);
	}
}


/** Don't destroy on round restart. */
function Reset();


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     bNonHumanControl=True
     BaseEyeHeight=0.000000
     EyeHeight=0.000000
     DrawType=DT_None
     bIgnoreEncroachers=True
     RemoteRole=ROLE_DumbProxy
     bCollideWorld=False
     bBlockActors=False
}
