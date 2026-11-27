/******************************************************************************
ONSSpecialPowerNodeShield

Creation date: 2010-07-03 08:50
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialPowerNodeShield extends ONSSpecialPowerCoreShield;


function PostBeginPlay()
{
	SetTimer(1.0, true);
}


function Timer()
{
	local ONSPowerNodeSpecial Node;
	
	Node = ONSPowerNodeSpecial(Owner);
	if (!bHidden && Node != None && Node.Health < Node.DamageCapacity && Node.ShieldedHealingPerSec > 0) {
		Node.Health = Min(Node.DamageCapacity, Node.Health + Node.ShieldedHealingPerSec);
		if (Node.Health == Node.DamageCapacity && Level.TimeSeconds - Node.HealingTime < 0.5) {
			Node.PlaySound(Node.HealedSound, SLOT_Misc, 5.0);
			Node.HealingTime = Level.TimeSeconds;
		}
		Node.NetUpdateTime = Level.TimeSeconds - 1;
	}
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     DrawScale3D=(X=1.000000,Y=1.000000)
     PrePivot=(Z=-220.000000)
}
