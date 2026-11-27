/******************************************************************************
ONSSpecialPowerCoreShield

Creation date: 2010-07-03 08:41
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialPowerCoreShield extends ONSPowerCoreShield;


//=============================================================================
// Imports
//=============================================================================

// Original: #exec load file=OnslaughtSpecials2.usx (that file is lost).
// Resources\OnslaughtSpecials2Res.u carries group Meshes, extracted from the original .u.
#exec OBJ LOAD FILE=..\OnslaughtSpecials2\Resources\OnslaughtSpecials2Res.u PACKAGE=OnslaughtSpecials2


simulated function Touch(Actor Other)
{
	local vector HL, HN;
	
	if (Projectile(Other) != None) {
		TakeDamage(1, Other.Instigator, Other.Location, vect(0,0,0), Projectile(Other).MyDamageType);
		if (TraceThisActor(HL, HN, Other.Location + Other.Velocity, Other.Location - Other.Velocity))
			Projectile(Other).Explode(HL, HN);
		else
			Projectile(Other).Explode(Other.Location, Normal(Other.Velocity));
	}
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     StaticMesh=StaticMesh'OnslaughtSpecials2.Meshes.PowerNodeShieldMesh'
     bUseCylinderCollision=False
}
