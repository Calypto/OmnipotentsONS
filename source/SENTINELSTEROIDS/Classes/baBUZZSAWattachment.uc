class baBUZZSAWattachment extends xWeaponAttachment;

var int firecount;

simulated event ThirdPersonEffects()
{
         PlayAnim('buz',1,0.0);
}

defaultproperties
{
     bRapidFire=True
     Mesh=SkeletalMesh'SENTINELSTEROIDS.U.B3rd'
     DrawScale=0.500000
}
