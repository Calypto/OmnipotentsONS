class OnsCClient extends ReplicationInfo;

var float VersionNumber;
var string ModuleName;
var config int DebugLogFlags;
var int DebugLogFlags_Info;
var int DebugLogFlags_Tick;
var int DebugLogFlags_Timer;
var int DebugLogFlags_CheckReplacement;
var int DebugLogFlags_Called;
var int DebugLogFlags_Called_Tick;
var int DebugLogFlags_Called_Timer;
var int DebugLogFlags_Called_CheckReplacement;
var OnsCCatcher cOnsCCatcher;

replication
{
   // Variables the server should send to the client.
   reliable if( Role==ROLE_Authority ) 
		VersionNumber, UpdateTrees;
}

simulated event PostNetBeginPlay()
{
	// On a listen server this also runs server-side for every remote player's OnsCClient:
	// only the local player's one gets a catcher.
	if ( ( Level.NetMode == NM_Client )
		|| ( ( PlayerController(Owner) != None ) && ( Viewport(PlayerController(Owner).Player) != None ) ) )
		{
		if ( 1 == ( DebugLogFlags & 1 ) )
			Log( "****"@ModuleName$".PostNetBeginPlay: ONS Christmas Client Version Number" @ VersionNumber);

		cOnsCCatcher = Spawn(class 'OnsChristmasOmni.OnsCCatcher');
		if (cOnsCCatcher==None)
			Log( "****"@ModuleName$".PostNetBeginPlay: Could not spawn OnsCCatcher");
		}
}

simulated function UpdateTrees( bool bSwap, int iFlags )
{
	if ( Level.NetMode != NM_DedicatedServer )
		{
		if ( 1 == ( DebugLogFlags & DebugLogFlags_Info ) )
			Log( "****"@ModuleName$".UpdateTrees: Server requested a tree color update.");
		if ( cOnsCCatcher != None )
			cOnsCCatcher.UpdateTrees( bSwap, iFlags );
		}
}

defaultproperties
{
     ModuleName="OnsCClient"
     DebugLogFlags=63
     DebugLogFlags_Info=1
     DebugLogFlags_Tick=2
     DebugLogFlags_Timer=4
     DebugLogFlags_CheckReplacement=8
     DebugLogFlags_Called=16
     DebugLogFlags_Called_Tick=32
     DebugLogFlags_Called_Timer=64
     DebugLogFlags_Called_CheckReplacement=128
     bAlwaysRelevant=False
     bOnlyRelevantToOwner=True
     NetPriority=3.000000
}
