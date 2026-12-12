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
local String Routine;

	if ( Level.NetMode != NM_DedicatedServer )
		{
		Routine = "PostNetBeginPlay";
		if ( 1 == ( DebugLogFlags & 1 ) )
			Log( "****"@ModuleName$"."$Routine$": ONS Christmas Client Version Number" @ VersionNumber);

		cOnsCCatcher = Spawn(class 'OnsChristmasOmni.OnsCCatcher');
		if (cOnsCCatcher==None)
			Log( "****"@ModuleName$"."$Routine$": Could not spawn OnsCCatcher");
		}
}

simulated function UpdateTrees( bool bSwap, int iFlags )
{
local String Routine;

	if ( Level.NetMode != NM_DedicatedServer )
		{
		Routine = "UpdateTrees";
		if ( 1 == ( DebugLogFlags & DebugLogFlags_Info ) )
			Log( "****"@ModuleName$"."$Routine$": Server requested a tree color update.");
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
     bOnlyRelevantToOwner=True
     NetPriority=3.000000
}
