//=============================================================================
// EXWoEAmmoPickup - A convenient superclass to group all WoE stuff together.
// http://come.to/MrEvil
//=============================================================================
class EXWoEAmmoPickup extends Ammo
	abstract
	hidedropdown;

function RespawnEffect()
{
	spawn(class'PlayerSpawnEffect');
}

defaultproperties
{
     DrawType=DT_StaticMesh
     MessageClass=Class'UnrealGame.PickupMessagePlus'
}
