//=============================================================================
// OnsCHats -- puts Santa hats on every player pawn, on each client.
// The server spawns one of these once hats are known to be wanted. It is bNetTemporary:
// each client gets it once (resent if lost) and its channel closes again, so neither it
// nor the hats it makes (client-side actors) keep a network channel open.
//=============================================================================
class OnsCHats extends ReplicationInfo;

var array<OnsChristmasHat> Hats;

simulated event PostNetBeginPlay()
{
	// Also runs on a listen server and in a standalone game, for the local view.
	if ( Level.NetMode != NM_DedicatedServer )
		SetTimer(0.1, true);
}

simulated function Timer()
{
	local int i, n;
	local OnsChristmasHat H;
	local UnrealPawn P;
	local Pawn HP;

	// Hats on pawns: drop the ones whose pawn left, knock off the dead pawns' hats.
	for ( i = Hats.Length - 1; i >= 0; i-- )
	{
		H = Hats[i];
		if ( H == None || H.bDeleteMe )
		{
			Hats.Remove(i, 1);
			continue;
		}
		HP = H.HatPawn;
		if ( HP == None )
		{
			H.Destroy();
			Hats.Remove(i, 1);
		}
		else if ( HP.Health <= 0 || HP.bTearOff )	// dead (also when gibbed: still readable while bDeleteMe)
		{
			H.FlyOff(HP);
			Hats.Remove(i, 1);
		}
		else if ( HP.bDeleteMe )	// out of relevance, not dead: no fly-off
		{
			H.Destroy();
			Hats.Remove(i, 1);
		}
		else if ( H.bHidden != HP.bHidden )	// driver hidden in a vehicle
			H.bHidden = HP.bHidden;
	}

	// Players and bots without a hat (no PRI: monsters, or not replicated yet).
	n = Hats.Length;
	foreach DynamicActors(class'UnrealPawn', P)
	{
		if ( P.Health <= 0 || P.bTearOff || P.PlayerReplicationInfo == None )
			continue;
		for ( i = 0; i < n; i++ )
			if ( Hats[i].HatPawn == P )
				break;
		if ( i < n )
			continue;
		H = Spawn(class'OnsChristmasHat', P,, P.Location, P.Rotation);
		if ( H != None )
		{
			H.AttachTo(P);
			H.bHidden = P.bHidden;
			Hats[Hats.Length] = H;
		}
	}
}

simulated event Destroyed()
{
	local int i;

	for ( i = 0; i < Hats.Length; i++ )
		if ( Hats[i] != None )
			Hats[i].Destroy();
	Hats.Length = 0;
	Super.Destroyed();
}

defaultproperties
{
     bNetTemporary=True
     bSkipActorPropertyReplication=True
     NetUpdateFrequency=1.000000
}
