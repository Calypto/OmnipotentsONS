//=============================================================================
// THE baOMEGA LAZER GUN
// BURST FIRE GUN
// by {DDG}Vaptor{S}
//
// http://DDG.o-f.com
//=============================================================================
class baOMEGAPickup extends AssaultRiflePickup
	placeable;
#exec OBJ LOAD FILE=WeaponStaticMesh.usx
#EXEC OBJ LOAD FILE=AW-Cubes.utx

defaultproperties
{
     StandUp=(Z=0.250000)
     MaxDesireability=0.750000
     InventoryType=Class'SENTINELSTEROIDS.baOMEGA'
     PickupMessage="You got the Goul gun."
     PickupSound=Sound'PickupSounds.FlakCannonPickup'
     PickupForce="baOMEGAPickup"
     StaticMesh=StaticMesh'WeaponStaticMesh.SniperRiflePickup'
     DrawScale=0.200000
}
