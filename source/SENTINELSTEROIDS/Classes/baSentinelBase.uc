//=============================================================================
// SentinelBase - Just a decoration for the ceiling cannon to sit on.
// http://come.to/MrEvil
//=============================================================================
class baSentinelBase extends Actor;

defaultproperties
{
     DrawType=DT_StaticMesh
     StaticMesh=StaticMesh'SENTINELSTEROIDS.U.CeilingCannonBase'
     PrePivot=(Z=-40.000000)
     AmbientGlow=64
     RemoteRole=ROLE_None
     bMovable=False
     bHardAttach=True
     CollisionRadius=0.000000
     CollisionHeight=0.000000
     bBlockZeroExtentTraces=False
     bBlockNonZeroExtentTraces=False
}
