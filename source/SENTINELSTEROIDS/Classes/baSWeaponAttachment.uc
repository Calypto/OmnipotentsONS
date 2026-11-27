//=============================================================================
// baSWeaponAttachment - Represents the gun itself, sitting atop the chassis.
// http://come.to/MrEvil
//=============================================================================
class baSWeaponAttachment extends Actor
	abstract;

defaultproperties
{
     DrawType=DT_Mesh
     bOnlyDrawIfAttached=True
     RemoteRole=ROLE_None
     AmbientGlow=64
}
