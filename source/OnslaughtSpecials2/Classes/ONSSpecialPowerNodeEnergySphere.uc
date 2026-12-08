/******************************************************************************
ONSSpecialPowerNodeEnergySphere

Creation date: 2010-07-04 00:47
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialPowerNodeEnergySphere extends ONSPowerNodeEnergySphere;


simulated event Tick(float DeltaTime)
{
	local PlayerController PC;
	local rotator FacePlayerRotation, YawRot;
	
	if (PowerNode != None && PowerNode.CoreStage != 4 && Level.TimeSeconds - LastRenderTime < 1) {
		InducerRotation.Yaw += InducerRotationSpeed * 65535 * DeltaTime;
		InducerRotation.Yaw = InducerRotation.Yaw & 65535;
		SetBoneRotation('EnergyInducers', InducerRotation, 0);
		
		PC = Level.GetLocalPlayerController();
		if (PC != None) {
			if (PC.Pawn != None)
				FacePlayerRotation = rotator((PC.Pawn.Location - Location) << Rotation);
			else
				FacePlayerRotation = rotator((PC.Location - Location) << Rotation);
			FacePlayerRotation *= -1;
			YawRot.Yaw = FacePlayerRotation.Yaw;
			SetBoneRotation('EnergyDome', YawRot, 0);
		}
	}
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


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     bStasis=True
}
