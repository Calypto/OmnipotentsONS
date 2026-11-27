//=============================================================================
// WoEWeaponPickup - - A convenient superclass to group all WoE stuff together.
// http://come.to/MrEvil
//=============================================================================
class EXWoEWeaponPickup extends UTWeaponPickup
	abstract
	hidedropdown
	placeable;

//bOnlyReplicateHidden is set false in WoEDMMutator to allow pickups to be placed directly and work in netgames, so set it back to true here.
auto state Pickup
{
	function Timer()
	{
		bOnlyReplicateHidden = true;
		Super.Timer();
	}
}

defaultproperties
{
     DrawType=DT_StaticMesh
}
