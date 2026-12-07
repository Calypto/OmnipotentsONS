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
Mesh-space centre of the stock node base mesh (PowerNodeBaseSM bounding box).
The catcher grows around this point, so every face of the base moves outward.
Growing around the node's PrePivot doesn't work: it lies about 12 mesh units above
the flat top of the base, so scaling would push the catcher's top face below the node's.
*/
var vector BaseMeshCenter;

/** Mesh-space enlargement of the catcher relative to the node's mesh. */
var vector CatcherScale;


/**
Copy the node's shape. Location and CollisionRadius/Height must equal the
node's, so splash damage hits both identically and the node can drop the duplicate.
*/
simulated function MatchNode()
{
	local vector Center, Offset, Scale3D;

	if (PowerNode.StaticMesh == class'ONSPowerNode'.default.StaticMesh)
		Center = BaseMeshCenter;
	else
		Center = PowerNode.PrePivot; // unknown mesh: grow around the actor location

	// world = Location + Rotation * Scale * (MeshPoint - PrePivot), so this
	// PrePivot scales the mesh by CatcherScale around Center
	Offset = PowerNode.PrePivot - Center;
	Offset.X /= CatcherScale.X;
	Offset.Y /= CatcherScale.Y;
	Offset.Z /= CatcherScale.Z;
	PrePivot = Center + Offset;

	Scale3D = PowerNode.DrawScale3D;
	SetStaticMesh(PowerNode.StaticMesh);
	SetDrawScale3D(Scale3D * CatcherScale);
	SetDrawScale(PowerNode.DrawScale);
	SurfaceType = PowerNode.SurfaceType;
	SetCollisionSize(PowerNode.CollisionRadius, PowerNode.CollisionHeight);

	// Link guns aim a locked beam at Location + 0.5 * BaseEyeHeight (beam effect: EyeHeight).
	// The node's Location is above the base, so move that point down into the base's centre.
	Offset = ((Center - PowerNode.PrePivot) * Scale3D * PowerNode.DrawScale) >> PowerNode.Rotation;
	BaseEyeHeight = 2 * Offset.Z;
	EyeHeight = BaseEyeHeight;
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
     BaseMeshCenter=(Z=7.438250)
     CatcherScale=(X=1.020000,Y=1.020000,Z=1.100000)
     DrawType=DT_StaticMesh
     bHidden=True
     bAlwaysRelevant=True
     NetUpdateFrequency=1.000000
     bUseCylinderCollision=False
     bBlockZeroExtentTraces=True
     bBlockNonZeroExtentTraces=False
}
