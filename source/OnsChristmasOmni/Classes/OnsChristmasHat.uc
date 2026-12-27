//-----------------------------------------------------------
// Santa hat (see OnsCWearable).
//-----------------------------------------------------------
class OnsChristmasHat extends OnsCWearable;

function FlyOff(Pawn P)
{
	local vector v;
	local xEmitter Trail;

	Super.FlyOff(P);
	SetDrawScale(0.25);

	v = VRand();
	v.Z = 300;
	Velocity = v << P.Rotation;

	Trail = Spawn(class'BloodJet', self,, Location, Rotation);
	if ( Trail != None )
	{
		Trail.LifeSpan = 5;
		Trail.SetPhysics(PHYS_Trailer);
	}
}

defaultproperties
{
     WearBone="Head"
     WearOffset=(Y=-15.000000)
     WearRotation=(Yaw=4096)
     Mesh=SkeletalMesh'OnsChristmasOmni.k_SantaHat'
     DrawScale=0.150000
     Skins(0)=Texture'OnsChristmasOmni.SantaHatTex'
}
