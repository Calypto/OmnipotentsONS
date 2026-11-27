/******************************************************************************
ONSSpecialNodeHealEffect

Creation date: 2010-08-08 18:40
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialNodeHealEffect extends ONSNodeHealEffect;


var rotator RepRotation;
var ONSPowerNodeSpecial OwnerNode;


replication
{
	reliable if (bNetInitial)
		RepRotation, OwnerNode;
}

simulated function PostNetBeginPlay()
{
	local int i;
	
	Super.PostNetBeginPlay();
	
	if (Role == ROLE_Authority) {
		OwnerNode = ONSPowerNodeSpecial(Owner);
		RepRotation = Rotation;
	}
	else if (RepRotation != rot(0,0,0))
		SetRotation(RepRotation);
	
	for (i = 0; i < Emitters.Length; ++i) {
		if (i >= 4 && OwnerNode != None)
			Emitters[i].StartLocationOffset = vect(0,0,1) * (363 - OwnerNode.SphereHeight);
		Emitters[i].CoordinateSystem = PTCS_Relative;
	}
}

//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
}
