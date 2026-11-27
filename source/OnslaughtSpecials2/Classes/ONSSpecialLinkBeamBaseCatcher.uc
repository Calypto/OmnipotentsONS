/******************************************************************************
ONSSpecialLinkBeamBaseCatcher

Holds on to a link beam aimed at the power node base. A hidden copy of the
node's static mesh, slightly enlarged so zero-extent traces hit it before the
node itself. Non-zero extent traces (players, vehicles, translocator discs)
pass through it, so they still interact with the node as usual.
******************************************************************************/

class ONSSpecialLinkBeamBaseCatcher extends ONSSpecialLinkBeamCatcher notplaceable cacheexempt;


/** Server-side typed reference to the owning node, for damage forwarding. */
var ONSPowerNodeSpecial SpecialNode;


/**
Copy the node's shape. Location and CollisionRadius/Height must equal the
node's, so splash damage hits both identically and the node can drop the duplicate.
*/
simulated function MatchNode()
{
	SetStaticMesh(PowerNode.StaticMesh);
	PrePivot = PowerNode.PrePivot;
	SetDrawScale3D(PowerNode.DrawScale3D);
	SetDrawScale(PowerNode.DrawScale * 1.02);
	SurfaceType = PowerNode.SurfaceType;
	SetCollisionSize(PowerNode.CollisionRadius, PowerNode.CollisionHeight);
}


simulated event PostBeginPlay()
{
	// server: PowerNode was set from Owner in PreBeginPlay
	if (PowerNode != None) {
		SpecialNode = ONSPowerNodeSpecial(PowerNode);
		MatchNode();
	}
}


simulated event PostNetBeginPlay()
{
	// client: PowerNode was replicated, PrePivot and DrawScale3D were not
	if (PowerNode != None)
		MatchNode();
}


function TakeDamage(int Damage, Pawn InstigatedBy, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	if (SpecialNode != None)
		SpecialNode.CatcherTakeDamage(Damage, InstigatedBy, HitLocation, Momentum, DamageType);
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     DrawType=DT_StaticMesh
     bHidden=True
     bAlwaysRelevant=True
     NetUpdateFrequency=1.000000
     bUseCylinderCollision=False
     bBlockZeroExtentTraces=True
     bBlockNonZeroExtentTraces=False
}
