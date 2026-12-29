// ============================================================================
// Link Goliath
// A Goliath whose shells heal teammates and hurt enemies, powered up by linkers.
// Extends LinkTank3 for its link counting, HUD and laser turret; the driving,
// firing and zoom code goes straight back to the stock Goliath.
// ============================================================================
class LinkGoliathOmni extends LinkTank3;

#exec OBJ LOAD FILE=..\Animations\ONSNewTank-A.ukx
#exec OBJ LOAD FILE=..\Textures\VMVehicles-TX.utx
#exec OBJ LOAD FILE=..\StaticMeshes\ONSDeadVehicles-SM.usx

// LinkGoliathTex.utx, made by Textures\build_goliath_tex.bat:
// LinkGoliathBodyRed/Blue: the stock Goliath skin with the Heavy Link Tank's team colors (red a bit darker) and darker
//   light grey armor. The stock team color is only added on top, which can't make a real blue.
// LinkGoliathAccentMask, LinkGoliathGlow0-3: a mask over the hull's recesses, vents and slots, and an animated energy texture
//   per link level. Made by Textures\make_goliath_accents.sh, which has the same colors as LinkColors.
#exec OBJ LOAD FILE=LinkGoliathTex.utx

var() color LinkColors[4];		// Shell, muzzle flash and explosion color at 0, 1, 2 and 3+ linkers
var Material AccentSkins[8];	// Hull and cannon skins at 0, 1, 2 and 3+ linkers: red team, then blue team
var() float EnginePitchScale;	// Engine start and stop sound pitch, 1.0 is the stock Goliath
var() Sound EngineStartSound, EngineStopSound;	// instead of StartUpSound and ShutDownSound, which always play at normal pitch
var LinkGoliathCannon Cannon;	// from Attach, because only the driver's client fills Weapons

// ============================================================================
// Link accents
// ============================================================================
simulated event Attach(Actor Other)
{
	if (LinkGoliathCannon(Other) != None)
	{
		Cannon = LinkGoliathCannon(Other);
		if (Skins.Length > 0)
			Cannon.Skins[0] = Skins[0];
	}
}

simulated function PostNetBeginPlay()
{
	Super.PostNetBeginPlay();

	if (Level.NetMode != NM_DedicatedServer)
		UpdateAccents();
}

// The parent puts the unlinked skin back
simulated event TeamChanged()
{
	Super.TeamChanged();

	if (Level.NetMode != NM_DedicatedServer)
		UpdateAccents();
}

// Clients: Links may have changed. This also works on a parked tank, which doesn't tick.
simulated event PostNetReceive()
{
	UpdateAccents();
}

simulated function UpdateAccents()
{
	local int i;
	local Material Skin;

	// A wreck has no skins
	if (Skins.Length == 0)
		return;

	i = Min(Links, 3);
	if (Team == 1)
		i += 4;
	Skin = default.AccentSkins[i];

	if (Skins[0] != Skin)
		Skins[0] = Skin;
	if (Cannon != None && Cannon.Skins[0] != Skin)
		Cannon.Skins[0] = Skin;
}

// ============================================================================
// Link counting
// The parent only counts while someone drives or mans the turret. A parked tank
// doesn't tick, so a linker wakes it up, and it goes back to sleep without links.
// ============================================================================
function bool HealDamage(int Amount, Controller Healer, class<DamageType> DamageType)
{
	if (!bDriving && Health > 0 && Healer != None && TeamLink(Healer.GetTeamNum()))
		Enable('Tick');

	return Super.HealDamage(Amount, Healer, DamageType);
}

simulated event DrivingStatusChanged()
{
	Super.DrivingStatusChanged();

	// Keep counting after the driver leaves, until the links are gone
	if (!bDriving && Role == ROLE_Authority && Links > 0)
		Enable('Tick');
}

function ResetLinks()
{
	local int OldLinks;

	OldLinks = Links;
	Super.ResetLinks();

	if (Links != OldLinks)
	{
		NetUpdateTime = Level.TimeSeconds - 1;
		if (Level.NetMode != NM_DedicatedServer)
			UpdateAccents();
	}
}

simulated event Tick(float DT)
{
	if (bDriving)
		Super(ONSHoverTank).Tick(DT);

	if (Role == ROLE_Authority)
	{
		if (Level.TimeSeconds >= NextLinkCount)
			ResetLinks();
		if (!bDriving && Links == 0 && Level.TimeSeconds - LastLinkedTime > LINK_DECAY_TIME)
			Disable('Tick');
	}
}

// ============================================================================
// Engine start and stop sounds, played like the stock ones but with a pitch
// ============================================================================
function KDriverEnter(Pawn P)
{
	Super.KDriverEnter(P);
	PlaySound(EngineStartSound, SLOT_None, 1.0,,, EnginePitchScale);
}

function DriverLeft()
{
	Super.DriverLeft();
	PlaySound(EngineStopSound, SLOT_None, 1.0,,, EnginePitchScale);
}

// ============================================================================
// Stock Goliath controls: fire shells, alt fire zooms
// ============================================================================
function Fire(optional float F)
{
	Super(ONSHoverTank).Fire(F);
}

function AltFire(optional float F)
{
	Super(ONSHoverTank).AltFire(F);
}

function VehicleCeaseFire(bool bWasAltFire)
{
	Super(ONSHoverTank).VehicleCeaseFire(bWasAltFire);
}

simulated function ClientVehicleCeaseFire(bool bWasAltFire)
{
	Super(ONSHoverTank).ClientVehicleCeaseFire(bWasAltFire);
}

simulated function SetupTreads()
{
	Super(ONSHoverTank).SetupTreads();
}

// ============================================================================
// Precaching
// ============================================================================
static function StaticPrecache(LevelInfo L)
{
	local int i;

	Super(ONSHoverTank).StaticPrecache(L);

	for (i = 0; i < 8; i++)
		L.AddPrecacheMaterial(default.AccentSkins[i]);
}

simulated function UpdatePrecacheMaterials()
{
	local int i;

	for (i = 0; i < 8; i++)
		Level.AddPrecacheMaterial(AccentSkins[i]);

	Super(ONSHoverTank).UpdatePrecacheMaterials();
}

// ============================================================================

defaultproperties
{
     LinkColors(0)=(R=40,G=255,B=40,A=255)
     LinkColors(1)=(R=175,G=255,B=25,A=255)
     LinkColors(2)=(R=245,G=240,B=25,A=255)
     LinkColors(3)=(R=255,G=185,B=20,A=255)

     EnginePitchScale=0.900000 // Start/stop engine pitch
     StartUpSound=None
     ShutDownSound=None
     EngineStartSound=Sound'ONSVehicleSounds-S.Tank.TankStart01'
     EngineStopSound=Sound'ONSVehicleSounds-S.Tank.TankStop01'

     bNetNotify=True // for PostNetReceive

     // The energy texture tiles 8 times over the hull skin and slowly drifts. SelfIllumination has to be a
     // plain texture under its modifiers, so each link level has its own instead of a tinted one.
     Begin Object Class=TexScaler Name=LinkGoliathScaler0
         UScale=0.125000
         VScale=0.125000
         Material=Texture'LinkGoliathTex.LinkGoliathGlow0'
     End Object
     Begin Object Class=TexPanner Name=LinkGoliathPanner0
         PanDirection=(Yaw=8192)
         PanRate=0.050000
         Material=TexScaler'LinkGoliathScaler0'
     End Object
     Begin Object Class=TexScaler Name=LinkGoliathScaler1
         UScale=0.125000
         VScale=0.125000
         Material=Texture'LinkGoliathTex.LinkGoliathGlow1'
     End Object
     Begin Object Class=TexPanner Name=LinkGoliathPanner1
         PanDirection=(Yaw=8192)
         PanRate=0.050000
         Material=TexScaler'LinkGoliathScaler1'
     End Object
     Begin Object Class=TexScaler Name=LinkGoliathScaler2
         UScale=0.125000
         VScale=0.125000
         Material=Texture'LinkGoliathTex.LinkGoliathGlow2'
     End Object
     Begin Object Class=TexPanner Name=LinkGoliathPanner2
         PanDirection=(Yaw=8192)
         PanRate=0.050000
         Material=TexScaler'LinkGoliathScaler2'
     End Object
     Begin Object Class=TexScaler Name=LinkGoliathScaler3
         UScale=0.125000
         VScale=0.125000
         Material=Texture'LinkGoliathTex.LinkGoliathGlow3'
     End Object
     Begin Object Class=TexPanner Name=LinkGoliathPanner3
         PanDirection=(Yaw=8192)
         PanRate=0.050000
         Material=TexScaler'LinkGoliathScaler3'
     End Object
     Begin Object Class=Shader Name=LinkGoliathSkinRed0
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyRed'
         SelfIllumination=TexPanner'LinkGoliathPanner0'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyRed'
     End Object
     AccentSkins(0)=Shader'LinkGoliathSkinRed0'
     Begin Object Class=Shader Name=LinkGoliathSkinRed1
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyRed'
         SelfIllumination=TexPanner'LinkGoliathPanner1'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyRed'
     End Object
     AccentSkins(1)=Shader'LinkGoliathSkinRed1'
     Begin Object Class=Shader Name=LinkGoliathSkinRed2
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyRed'
         SelfIllumination=TexPanner'LinkGoliathPanner2'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyRed'
     End Object
     AccentSkins(2)=Shader'LinkGoliathSkinRed2'
     Begin Object Class=Shader Name=LinkGoliathSkinRed3
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyRed'
         SelfIllumination=TexPanner'LinkGoliathPanner3'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyRed'
     End Object
     AccentSkins(3)=Shader'LinkGoliathSkinRed3'
     Begin Object Class=Shader Name=LinkGoliathSkinBlue0
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
         SelfIllumination=TexPanner'LinkGoliathPanner0'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
     End Object
     AccentSkins(4)=Shader'LinkGoliathSkinBlue0'
     Begin Object Class=Shader Name=LinkGoliathSkinBlue1
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
         SelfIllumination=TexPanner'LinkGoliathPanner1'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
     End Object
     AccentSkins(5)=Shader'LinkGoliathSkinBlue1'
     Begin Object Class=Shader Name=LinkGoliathSkinBlue2
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
         SelfIllumination=TexPanner'LinkGoliathPanner2'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
     End Object
     AccentSkins(6)=Shader'LinkGoliathSkinBlue2'
     Begin Object Class=Shader Name=LinkGoliathSkinBlue3
         Diffuse=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
         SelfIllumination=TexPanner'LinkGoliathPanner3'
         SelfIlluminationMask=Texture'LinkGoliathTex.LinkGoliathAccentMask'
         FallbackMaterial=Texture'LinkGoliathTex.LinkGoliathBodyBlue'
     End Object
     AccentSkins(7)=Shader'LinkGoliathSkinBlue3'
     RedSkin=Shader'LinkGoliathSkinRed0'
     BlueSkin=Shader'LinkGoliathSkinBlue0'
     Skins(0)=Shader'LinkGoliathSkinRed0'

     // Unindexed on purpose: this empties LinkTank3's two-seat list first
     PassengerWeapons=((WeaponPawnClass=Class'LinkVehiclesOmni.LinkGoliathTurretPawn',WeaponBone="MachineGunTurret"))
     DriverWeapons(0)=(WeaponClass=Class'LinkVehiclesOmni.LinkGoliathCannon',WeaponBone="TankCannonWeapon")
     bHasAltFire=False

     VehiclePositionString="in a Link Goliath"
     VehicleNameString="Link Goliath )o("
     RanOverDamageType=Class'LinkVehiclesOmni.DamTypeLinkGoliathRoadkill'
     CrushedDamageType=Class'LinkVehiclesOmni.DamTypeLinkGoliathPancake'

     // Everything below is the stock Goliath value that LinkTank3 changed
     Mesh=SkeletalMesh'ONSNewTank-A.HoverTank'
     Skins(1)=Texture'VMVehicles-TX.HoverTankGroup.tankTreads'
     Skins(2)=Texture'VMVehicles-TX.HoverTankGroup.tankTreads'
     Health=800
     HealthMax=1200.000000
     DestroyedVehicleMesh=StaticMesh'ONSDeadVehicles-SM.TankDead'
     DestructionEffectClass=Class'Onslaught.ONSVehicleExplosionEffect'
     DisintegrationEffectClass=Class'Onslaught.ONSVehDeathHoverTank'
     DisintegrationHealth=-125.000000
     FPCamPos=(X=-70.000000,Y=0.000000,Z=130.000000)
     FPCamViewOffset=(X=90.000000,Y=0.000000,Z=0.000000)
     TPCamLookat=(X=-50.000000,Y=0.000000,Z=0.000000)
     TPCamWorldOffset=(X=0.000000,Y=0.000000,Z=250.000000)
     MaxSteerTorque=100.000000
     MaxGroundSpeed=800.000000
     HoverCheckDist=65.000000
     Begin Object Class=KarmaParamsRBFull Name=KParams0
         KInertiaTensor(0)=1.300000
         KInertiaTensor(3)=4.000000
         KInertiaTensor(5)=4.500000
         KLinearDamping=0.000000
         KAngularDamping=0.000000
         KStartEnabled=True
         KMaxSpeed=800.000000
         bHighDetailOnly=False
         bClientOnly=False
         bKDoubleTickRate=True
         bKStayUpright=True
         bKAllowRotate=True
         bDestroyOnWorldPenetrate=True
         bDoSafetime=True
         KFriction=0.500000
     End Object
     KParams=KarmaParamsRBFull'LinkVehiclesOmni.LinkGoliathOmni.KParams0'
}
