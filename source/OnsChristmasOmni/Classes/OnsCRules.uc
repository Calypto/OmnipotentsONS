//=============================================================================
// OnsCRules -- puts a head in the killer's Santa bag.
//=============================================================================
class OnsCRules extends GameRules;

var OnsCClient Client;

function ScoreKill(Controller Killer, Controller Killed)
{
	// By player, not by pawn: kills made from a vehicle count too.
	if ( Killer != None && Killer != Killed && Killer.Pawn != None && Killer.PlayerReplicationInfo != None )
		Client.AddHead(Killer.PlayerReplicationInfo.PlayerID);
	Super.ScoreKill(Killer, Killed);
}

defaultproperties
{
}
