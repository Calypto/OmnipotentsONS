//=============================================================================
// OnsCBagHead -- a head that falls out of a Santa bag. Client-side only, like the bag.
//=============================================================================
class OnsCBagHead extends GibHead;

final function FlyOff(rotator Dir)
{
	local vector v;

	LifeSpan = 10 + 5 * FRand();
	RandSpin(125000);

	v = VRand();
	v.X += 300 * FRand() - 150;
	v.Y += 300 * FRand() - 150;
	v.Z = 150 + 150 * FRand();
	Velocity = v << Dir;
}

defaultproperties
{
     DrawType=DT_StaticMesh
     StaticMesh=StaticMesh'XEffects.GibOrganicHead'
     DrawScale=0.300000
     Skins(0)=Texture'XEffects.GibOrganicGreen'
     CollisionRadius=6.000000
     CollisionHeight=5.000000
}
