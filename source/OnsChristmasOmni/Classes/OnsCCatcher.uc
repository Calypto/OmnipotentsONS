//=============================================================================
// OnsCCatcher. -- This baby does it all.
//=============================================================================
class OnsCCatcher extends Actor;

var config string RedTeamPowerCoreString, BlueTeamPowerCoreString;
var config string RedPowerCoreAttackedString, BluePowerCoreAttackedString;
var config string RedPowerNodeAttackedString, BluePowerNodeAttackedString;
var config string RedPowerCoreDestroyedString, BluePowerCoreDestroyedString;
var config string RedPowerNodeDestroyedString, BluePowerNodeDestroyedString;
var config string RedPowerCoreCriticalString, BluePowerCoreCriticalString;
var config string RedPowerCoreVulnerableString, BluePowerCoreVulnerableString;
var config string RedPowerNodeUnderConstructionString, BluePowerNodeUnderConstructionString;
var config string RedPowerCoreDamagedString, BluePowerCoreDamagedString;
var config string RedPowerNodeSeveredString, BluePowerNodeSeveredString;
var config string InvincibleCoreString;
var config string UnattainableNodeString;
var config string PressUseToTeleportString;
var config string PowerCoresAreDrainingString;
var config string UnhealablePowerCoreString;
var config int DebugLogFlags;
var int DebugLogFlags_Info;
var int DebugLogFlags_Tick;
var int DebugLogFlags_Timer;
var int DebugLogFlags_CheckReplacement;
var int DebugLogFlags_Called;
var int DebugLogFlags_Called_Tick;
var int DebugLogFlags_Called_Timer;
var int DebugLogFlags_Called_CheckReplacement;
var string ModuleName;

var Name SoundName[16];

// Announcer sounds resolved once per map (see ResolveXMasSounds).
var Sound XMasSounds[16];
var bool bSoundsResolved;
var bool bHaveSounds;
// Only default.bNoAnnouncerPackage is used: "neither announcer package is installed" for the
// rest of the client session, so the failing disk search isn't repeated on every map.
var bool bNoAnnouncerPackage;

var bool Initialized;
var bool bFinalTreeSMCouldBeWrong;
var bool bInitialTreeSMCouldBeWrong;
var StaticMesh XMasTreeDeadUsx;
var StaticMesh XMasTreeRedLiveUsx;
var StaticMesh XMasTreeBlueLiveUsx;
var Material XMasTreeDeadUtx;
var Material XMasTreeRedLiveUtx;
var Material XMasTreeBlueLiveUtx;
var Material XMasWreathRedConstructingUtx[2];
var Material XMasWreathRedActiveUtx[2];
var Material XMasWreathBlueConstructingUtx[2];
var Material XMasWreathBlueActiveUtx[2];
var mesh XMasWreathMesh;

simulated function UpdatePrecacheMaterials()
{
	local int i;

	for ( i=0; i<2; i++ )
		Level.AddPrecacheMaterial(XMasWreathRedConstructingUtx[i]);

	for ( i=0; i<2; i++ )
		Level.AddPrecacheMaterial(XMasWreathBlueConstructingUtx[i]);

	for ( i=0; i<2; i++ )
		Level.AddPrecacheMaterial(XMasWreathRedActiveUtx[i]);

	for ( i=0; i<2; i++ )
		Level.AddPrecacheMaterial(XMasWreathBlueActiveUtx[i]);

    Super.UpdatePrecacheMaterials();
}

simulated function PostNetBeginPlay()
{
local String Routine;
local ONSPowerCore cONSPowerCore;
local ONSPowerNodeEnergySphere cONSPowerNodeEnergySphere;
local AnnouncerVoice cAnnouncerVoice;

	Super.PostNetBeginPlay();
	if ( Level.NetMode != NM_DedicatedServer )
		{
		Routine = "PostNetBeginPlay";
		if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
			Log( "****"@ModuleName$"."$Routine$": Called" );

		log("###############################");
		log("#    ONS Christmas (Client)   #");
		log("#         UT2004 Omni         #");
		log("#       By TheCatcher         #");
		log("#    Inspired by Dr.SiN's     #");
		log("#    CaptureTheTree for UT    #");
		log("###############################");

		bFinalTreeSMCouldBeWrong = True;
		bInitialTreeSMCouldBeWrong = True;

		ForEach DynamicActors(Class'ONSPowerCore', cONSPowerCore)
			{
			if ( cONSPowerCore.IsA('ONSPowerCoreRed') )
				{
				if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
					Log( "****"@ModuleName$"."$Routine$": Replacing Red PowerCore" );
				ReplaceONSPowerCoreRed( cONSPowerCore );
				}
			if ( cONSPowerCore.IsA('ONSPowerCoreBlue') )
				{
				if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
					Log( "****"@ModuleName$"."$Routine$": Replacing Blue PowerCore" );
				ReplaceONSPowerCoreBlue( cONSPowerCore );
				}
			}

		if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
			Log( "****"@ModuleName$"."$Routine$": Replacing Onslaught Messages" );
		ReplaceONSMessages( class'ONSOnslaughtMessage' );

		ForEach DynamicActors(Class'ONSPowerNodeEnergySphere', cONSPowerNodeEnergySphere)
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
				Log( "****"@ModuleName$"."$Routine$": Replacing ONSPowerNodeEnergySphere" );
			ReplaceONSPowerNodeEnergySphere( cONSPowerNodeEnergySphere );
			}

	// Changing the Announcer voice at this point doesn't seem to stick, doing it again after the pre-cache seems to fix it	
	// So do a SetTimer for few seconds from now, to replace the AnnouncerVoice, again.

		ResolveXMasSounds();
		if ( bHaveSounds )
			{
			ForEach DynamicActors(Class'AnnouncerVoice', cAnnouncerVoice)
				{
				if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
					Log( "****"@ModuleName$"."$Routine$": Replacing ONSSounds for"@cAnnouncerVoice.AnnouncerName );
				ReplaceONSSounds( cAnnouncerVoice );
				}
			SetTimer( 4, False );
			}
		}
}

simulated function Timer()
{
local String Routine;
local AnnouncerVoice cAnnouncerVoice;

	if ( Level.NetMode != NM_DedicatedServer )
		{
		Routine = "Timer";
		if ( 0 != ( DebugLogFlags & DebugLogFlags_Called_Timer ) )
			Log( "****"@ModuleName$"."$Routine$": Called" );

		if ( !bHaveSounds )
			return;

		ForEach DynamicActors(Class'AnnouncerVoice', cAnnouncerVoice)
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
				Log( "****"@ModuleName$"."$Routine$": Replacing ONSSounds for"@cAnnouncerVoice.AnnouncerName@", again." );
			ReplaceONSSounds( cAnnouncerVoice );
			}
		}
}

simulated function Reset()
{
local String Routine;

	Super.Reset();
	if ( Level.NetMode != NM_DedicatedServer )
		{
		Routine = "Reset";
		if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
			Log( "****"@ModuleName$"."$Routine$": Called" );
		}
}

simulated function bool CheckReplacement(Actor Other, out byte bSuperRelevant)
{
local String Routine;

	if ( Level.NetMode != NM_DedicatedServer )
		{
		Routine = "CheckReplacement";
		if ( 0 != ( DebugLogFlags & DebugLogFlags_Called_CheckReplacement ) )
			Log( "****"@ModuleName$"."$Routine$": Called" );

		if ( Other.IsA('ONSPowerCoreRed') )
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_CheckReplacement ) )
				Log( "****"@ModuleName$"."$Routine$": Replacing Red PowerCore" );
			ReplaceONSPowerCoreRed( ONSPowerCore( Other ) );
			}
		if ( Other.IsA('ONSPowerCoreBlue') )
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_CheckReplacement ) )
				Log( "****"@ModuleName$"."$Routine$": Replacing Blue PowerCore" );
			ReplaceONSPowerCoreBlue( ONSPowerCore( Other ) );
			}
		if ( Other.IsA('ONSPowerNodeEnergySphere') )
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_CheckReplacement ) )
				Log( "****"@ModuleName$"."$Routine$": Replacing ONSPowerNodeEnergySphere" );
			ReplaceONSPowerNodeEnergySphere( ONSPowerNodeEnergySphere(Other) );
			}
		if ( Other.IsA('AnnouncerVoice') )
			{
			if ( 0 != ( DebugLogFlags & DebugLogFlags_CheckReplacement ) )
				Log( "****"@ModuleName$"."$Routine$": Replacing ONSSounds for"@AnnouncerVoice(Other).AnnouncerName );
			ReplaceONSSounds( AnnouncerVoice(Other) );
			}
		}
	bSuperRelevant = 0;
	return true;
}

simulated function UpdateTrees( bool bSwap, int iFlags )
{
local String			Routine;
local ONSPowerCore		cONSPowerCore;

	Routine = "UpdateTrees";
	if ( 1 == ( DebugLogFlags & 1 ) )
		Log( "****"@ModuleName$"."$Routine$": Server requested a tree color update.");

	ForEach DynamicActors(Class'ONSPowerCore', cONSPowerCore)
		{
		if ( bSwap )
			{
			if ( cONSPowerCore.IsA('ONSPowerCoreRed') )
				{
				if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
					Log( "****"@ModuleName$"."$Routine$": Replacing Red PowerCore with a Blue Tree" );
				cONSPowerCore.Skins = cONSPowerCore.BlueConstructingSkins;
				}
			if ( cONSPowerCore.IsA('ONSPowerCoreBlue') )
				{
				if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
					Log( "****"@ModuleName$"."$Routine$": Replacing Blue PowerCore with a Red Tree" );
				cONSPowerCore.Skins = cONSPowerCore.RedConstructingSkins;
				}
			}
		else
			{
			if ( cONSPowerCore.IsA('ONSPowerCoreRed') )
				{
				if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
					Log( "****"@ModuleName$"."$Routine$": Replacing Red PowerCore with a Red Tree" );
				cONSPowerCore.Skins = cONSPowerCore.RedConstructingSkins;
				}
			if ( cONSPowerCore.IsA('ONSPowerCoreBlue') )
				{
				if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
					Log( "****"@ModuleName$"."$Routine$": Replacing Blue PowerCore with a Blue Tree" );
				cONSPowerCore.Skins = cONSPowerCore.BlueConstructingSkins;
				}
			}
		}
}

// Resolves the Grinch announcer sounds once. The announcer packages are optional; a
// DynamicLoadObject into a package that isn't installed searches every Paths= entry on disk
// and throws (~5ms each), so probe once and remember the result.
simulated function ResolveXMasSounds()
{
local string Pkg;
local int i;

	if ( bSoundsResolved )
		return;
	bSoundsResolved = true;

	// Already in memory (e.g. loaded through the server's ServerPackages)? Probe a Sound, not the
	// Package: a failed DynamicLoadObject leaves an empty Package object of that name behind.
	if ( FindObject("OnsChristmasAnnouncerHQ."$SoundName[0], class'Sound') != None )
		Pkg = "OnsChristmasAnnouncerHQ.";
	else if ( FindObject("OnsChristmasAnnouncerLQ."$SoundName[0], class'Sound') != None )
		Pkg = "OnsChristmasAnnouncerLQ.";
	else
		{
		if ( default.bNoAnnouncerPackage )
			return;
		// Not loaded: one disk probe per package, once per game session.
		if ( DynamicLoadObject("OnsChristmasAnnouncerHQ."$SoundName[0], class'Sound', true) != None )
			Pkg = "OnsChristmasAnnouncerHQ.";
		else if ( DynamicLoadObject("OnsChristmasAnnouncerLQ."$SoundName[0], class'Sound', true) != None )
			Pkg = "OnsChristmasAnnouncerLQ.";
		else
			{
			default.bNoAnnouncerPackage = true;
			if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
				Log( "****"@ModuleName$".ResolveXMasSounds: No OnsChristmasAnnouncer package installed" );
			return;
			}
		}

	// The package's linker exists now, so these don't touch the disk search.
	for ( i = 0; i < 16; i++ )
		{
		XMasSounds[i] = Sound(DynamicLoadObject(Pkg$SoundName[i], class'Sound', true));
		if ( XMasSounds[i] != None )
			bHaveSounds = true;
		else if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
			Log( "****"@ModuleName$".ResolveXMasSounds: Couldn't load"@Pkg$SoundName[i] );
		}
}

simulated function ReplaceONSSounds(AnnouncerVoice AV)
{
local int i, j, n;

	ResolveXMasSounds();
	if ( !bHaveSounds )
		return;

	if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
		Log( "****"@ModuleName$".ReplaceONSSounds:"@AV.AnnouncerName@"currently has"@AV.CachedSounds.Length@"announcments cached" );

	// Same result as AV.PrecacheFallbackPackage(), minus its DynamicLoadObject per sound.
	for ( i = 0; i < 16; i++ )
		{
		if ( XMasSounds[i] == None )
			continue;
		n = AV.CachedSounds.Length;
		for ( j = 0; j < n; j++ )
			if ( AV.CachedSounds[j].CacheName == SoundName[i] )
				break;
		if ( j == n )
			{
			AV.CachedSounds.Length = n + 1;
			AV.CachedSounds[n].CacheName = SoundName[i];
			}
		AV.CachedSounds[j].CacheSound = XMasSounds[i];
		if ( 0 != ( DebugLogFlags & DebugLogFlags_Info ) )
			Log( "****"@ModuleName$".ReplaceONSSounds: Replacing/Adding"@SoundName[i] );
		}
}

simulated function ReplaceONSPowerCoreRed( ONSPowerCore cONSPowerCore)
{
local String Routine;

	Routine = "ReplaceONSPowerCoreRed";
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$"."$Routine$": Called" );

	cONSPowerCore.SetStaticMesh(XMasTreeRedLiveUsx);
	ReplaceONSPowerCoreCommon( cONSPowerCore );
}

simulated function ReplaceONSPowerCoreBlue( ONSPowerCore cONSPowerCore)
{
local String Routine;

	Routine = "ReplaceONSPowerCoreBlue";
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$"."$Routine$": Called" );

	cONSPowerCore.SetStaticMesh(XMasTreeBlueLiveUsx);
	ReplaceONSPowerCoreCommon( cONSPowerCore );
}

simulated function ReplaceONSPowerCoreCommon( ONSPowerCore cONSPowerCore)
{
local String Routine;

	Routine = "ReplaceONSPowerCoreCommon";
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$"."$Routine$": Called" );

	cONSPowerCore.Default.DeadStaticMesh = XMasTreeDeadUsx;
	cONSPowerCore.Default.RedConstructingSkins[0] = XMasTreeRedLiveUtx;
	cONSPowerCore.Default.RedActiveSkins[0] = XMasTreeRedLiveUtx;
	cONSPowerCore.Default.BlueConstructingSkins[0] = XMasTreeBlueLiveUtx;
	cONSPowerCore.Default.BlueActiveSkins[0] = XMasTreeBlueLiveUtx;

	cONSPowerCore.DeadStaticMesh = XMasTreeDeadUsx;
	cONSPowerCore.RedConstructingSkins[0] = XMasTreeRedLiveUtx;
	cONSPowerCore.RedActiveSkins[0] = XMasTreeRedLiveUtx;
	cONSPowerCore.BlueConstructingSkins[0] = XMasTreeBlueLiveUtx;
	cONSPowerCore.BlueActiveSkins[0] = XMasTreeBlueLiveUtx;
}

simulated function ReplaceONSPowerNodeEnergySphere( ONSPowerNodeEnergySphere cONSPowerNodeEnergySphere)
{
local String Routine;

	Routine = "ReplaceONSPowerNodeEnergySphere";
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$"."$Routine$": Called" );

	cONSPowerNodeEnergySphere.LinkMesh(XMasWreathMesh);
	cONSPowerNodeEnergySphere.RedConstructingSkins[0] = XMasWreathRedConstructingUtx[0];
	cONSPowerNodeEnergySphere.RedConstructingSkins[1] = XMasWreathRedConstructingUtx[1];
	cONSPowerNodeEnergySphere.BlueConstructingSkins[0] = XMasWreathBlueConstructingUtx[0];
	cONSPowerNodeEnergySphere.BlueConstructingSkins[1] = XMasWreathBlueConstructingUtx[1];
	cONSPowerNodeEnergySphere.RedActiveSkins[0] = XMasWreathRedActiveUtx[0];
	cONSPowerNodeEnergySphere.RedActiveSkins[1] = XMasWreathRedActiveUtx[1];
	cONSPowerNodeEnergySphere.BlueActiveSkins[0] = XMasWreathBlueActiveUtx[0];
	cONSPowerNodeEnergySphere.BlueActiveSkins[1] = XMasWreathBlueActiveUtx[1];
}

simulated function ReplaceONSMessages( class<ONSOnslaughtMessage> ONSOnslaughtMessage)
{
local String Routine;

	Routine = "ReplaceONSMessages";
	if ( 0 != ( DebugLogFlags & DebugLogFlags_Called ) )
		Log( "****"@ModuleName$"."$Routine$": Called" );

    ONSOnslaughtMessage.Default.RedTeamPowerCoreString = RedTeamPowerCoreString;
    ONSOnslaughtMessage.Default.BlueTeamPowerCoreString = BlueTeamPowerCoreString;
    ONSOnslaughtMessage.Default.InvincibleCoreString = InvincibleCoreString;
    ONSOnslaughtMessage.Default.UnattainableNodeString = UnattainableNodeString;
    ONSOnslaughtMessage.Default.RedPowerCoreAttackedString = RedPowerCoreAttackedString;
    ONSOnslaughtMessage.Default.BluePowerCoreAttackedString = BluePowerCoreAttackedString;
    ONSOnslaughtMessage.Default.RedPowerNodeAttackedString = RedPowerNodeAttackedString;
    ONSOnslaughtMessage.Default.BluePowerNodeAttackedString = BluePowerNodeAttackedString;
    ONSOnslaughtMessage.Default.RedPowerCoreDestroyedString = RedPowerCoreDestroyedString;
    ONSOnslaughtMessage.Default.BluePowerCoreDestroyedString = BluePowerCoreDestroyedString;
    ONSOnslaughtMessage.Default.RedPowerNodeDestroyedString = RedPowerNodeDestroyedString;
    ONSOnslaughtMessage.Default.BluePowerNodeDestroyedString = BluePowerNodeDestroyedString;
    ONSOnslaughtMessage.Default.RedPowerCoreCriticalString = RedPowerCoreCriticalString;
    ONSOnslaughtMessage.Default.BluePowerCoreCriticalString = BluePowerCoreCriticalString;
    ONSOnslaughtMessage.Default.PressUseToTeleportString = PressUseToTeleportString;
    ONSOnslaughtMessage.Default.RedPowerCoreVulnerableString = RedPowerCoreVulnerableString;
    ONSOnslaughtMessage.Default.BluePowerCoreVulnerableString = BluePowerCoreVulnerableString;
    ONSOnslaughtMessage.Default.RedPowerNodeUnderConstructionString = RedPowerNodeUnderConstructionString;
    ONSOnslaughtMessage.Default.BluePowerNodeUnderConstructionString = BluePowerNodeUnderConstructionString;
    ONSOnslaughtMessage.Default.RedPowerCoreDamagedString = RedPowerCoreDamagedString;
    ONSOnslaughtMessage.Default.BluePowerCoreDamagedString = BluePowerCoreDamagedString;
    ONSOnslaughtMessage.Default.RedPowerNodeSeveredString = RedPowerNodeSeveredString;
    ONSOnslaughtMessage.Default.BluePowerNodeSeveredString = BluePowerNodeSeveredString;
    ONSOnslaughtMessage.Default.PowerCoresAreDrainingString = PowerCoresAreDrainingString;
    ONSOnslaughtMessage.Default.UnhealablePowerCoreString = UnhealablePowerCoreString;
}

defaultproperties
{
     RedTeamPowerCoreString="Red Team Wreath Constructed!"
     BlueTeamPowerCoreString="Blue Team Wreath Constructed!"
     RedPowerCoreAttackedString="Red Team Christmas Tree is under Attack!"
     BluePowerCoreAttackedString="Blue Team Christmas Tree is under Attack!"
     RedPowerNodeAttackedString="Red Team Wreath is under Attack!"
     BluePowerNodeAttackedString="Blue Team Wreath is under Attack!"
     RedPowerCoreDestroyedString="Red Christmas Tree Destroyed"
     BluePowerCoreDestroyedString="Blue Christmas Tree Destroyed"
     RedPowerNodeDestroyedString="Red Wreath Destroyed"
     BluePowerNodeDestroyedString="Blue Wreath Destroyed"
     RedPowerCoreCriticalString="Red Christmas Tree is Critical!"
     BluePowerCoreCriticalString="Blue Christmas Tree is Critical!"
     RedPowerCoreVulnerableString="Red Christmas Tree is Vulnerable!"
     BluePowerCoreVulnerableString="Blue Christmas Tree is Vulnerable!"
     RedPowerNodeUnderConstructionString="Red Wreath under Construction!"
     BluePowerNodeUnderConstructionString="Blue Wreath under Construction!"
     RedPowerCoreDamagedString="Red Christmas Tree is at 50%!"
     BluePowerCoreDamagedString="Blue Christmas Tree is at 50%!"
     RedPowerNodeSeveredString="Red Wreath Isolated!"
     BluePowerNodeSeveredString="Blue Wreath Isolated!"
     InvincibleCoreString="You Are Unable To Damage Unlinked PowerNodes!"
     UnattainableNodeString="You Are Unable To Obtain Unlinked PowerNodes!"
     PressUseToTeleportString="Press Use to teleport to another node"
     PowerCoresAreDrainingString="PowerCores are draining!"
     UnhealablePowerCoreString="You can't heal your Christmas Tree!"
     DebugLogFlags_Info=1
     DebugLogFlags_Tick=2
     DebugLogFlags_Timer=4
     DebugLogFlags_CheckReplacement=8
     DebugLogFlags_Called=16
     DebugLogFlags_Called_Tick=32
     DebugLogFlags_Called_Timer=64
     DebugLogFlags_Called_CheckReplacement=128
     ModuleName="OnsCCatcher"
     SoundName(0)="Red_Powercore_under_attack"
     SoundName(1)="Blue_Powercore_under_attack"
     SoundName(2)="Red_Powercore_destroyed"
     SoundName(3)="Blue_Powercore_destroyed"
     SoundName(4)="Red_powernode_destroyed"
     SoundName(5)="Blue_powernode_destroyed"
     SoundName(6)="Red_Powercore_critical"
     SoundName(7)="Blue_Powercore_critical"
     SoundName(8)="Red_PowerCore_vulnerable"
     SoundName(9)="Blue_Powercore_vulnerable"
     SoundName(10)="Red_powernode_under_construction"
     SoundName(11)="Blue_powernode_under_construction"
     SoundName(12)="Red_Powercore_damaged"
     SoundName(13)="Blue_Powercore_damaged"
     SoundName(14)="Red_powernode_isolated"
     SoundName(15)="Blue_powernode_isolated"
     XMasTreeDeadUsx=StaticMesh'OnsChristmasOmni.XMasTreeDeadUsx'
     XMasTreeRedLiveUsx=StaticMesh'OnsChristmasOmni.XMasTreeRedUsx'
     XMasTreeBlueLiveUsx=StaticMesh'OnsChristmasOmni.XMasTreeBlueUsx'
     XMasTreeDeadUtx=Texture'OnsChristmasOmni.XMasTreeDeadUtx'
     XMasTreeRedLiveUtx=Texture'OnsChristmasOmni.XMasTreeRedUtx'
     XMasTreeBlueLiveUtx=Texture'OnsChristmasOmni.XMasTreeBlueUtx'
     XMasWreathRedConstructingUtx(0)=Texture'OnsChristmasOmni.XMasWreathRedUtx'
     XMasWreathRedConstructingUtx(1)=FinalBlend'ONSstructureTextures.CoreGroup.InvisibleFinal'
     XMasWreathRedActiveUtx(0)=Texture'OnsChristmasOmni.XMasWreathRedUtx'
     XMasWreathRedActiveUtx(1)=FinalBlend'ONSstructureTextures.CoreBreachGroup.PowerNodeREDfb'
     XMasWreathBlueConstructingUtx(0)=Texture'OnsChristmasOmni.XMasWreathBlueUtx'
     XMasWreathBlueConstructingUtx(1)=FinalBlend'ONSstructureTextures.CoreGroup.InvisibleFinal'
     XMasWreathBlueActiveUtx(0)=Texture'OnsChristmasOmni.XMasWreathBlueUtx'
     XMasWreathBlueActiveUtx(1)=FinalBlend'ONSstructureTextures.CoreBreachGroup.PowerNodeBlueFB'
     XMasWreathMesh=SkeletalMesh'OnsChristmasOmni.XMasWreathNull'
     bHidden=True
     RemoteRole=ROLE_SimulatedProxy
}
