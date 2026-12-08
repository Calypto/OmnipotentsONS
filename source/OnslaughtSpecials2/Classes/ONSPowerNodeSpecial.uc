/******************************************************************************
ONSPowerNodeStandalone

Creation date: 2010-06-25 20:53
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSPowerNodeSpecial extends ONSPowerNodeNeutral PerObjectConfig;


//=============================================================================
// Imports
//=============================================================================

#exec audio import group=Announcements file=Sounds\A_StatusAnnouncer_RedControlsTheCountdownNode.wav
#exec audio import group=Announcements file=Sounds\A_StatusAnnouncer_BlueControlsTheCountdownNode.wav
#exec audio import group=Announcements file=Sounds\A_StatusAnnouncer_CountdownNodeDestroyed.wav


//=============================================================================
// Structs
//=============================================================================

struct TAnnouncement {
	var() Sound AnnouncementSound;
	var() name AnnouncementName;
	var() localized string AnnouncementText;
};


//=============================================================================
// Properties
//=============================================================================

/** The node's health. */
var() int  NodeHealth;

/** How much damage this node takes while it's isolated. */
var() int IsolatedDamagePerSec;

/** Multiplier for linkgun healing. */
var() float LinkHealMultiplier;

/** The node will regenerate this many hitpoints per second while it is shielded. */
var() int ShieldedHealingPerSec;

/**
A list of vehicle factories, turrets, playerstarts, teleporter pads, team
banners, node weapon lockers and other compatible actors, that should be
considered closest to this node even if other nodes are actually closer.
(You should use only special nodes/cores for this feature to work properly.)
*/
var() edfindable array<Actor> ForcedCloseActors;

/** Matching actors are added to the ForcedCloseActors list. */
var() array<name> ForcedCloseActorTags;

/** If the node is not upright, should its skybeam be? */
var() bool bNodeBeamAlwaysUpright;

/** How high above the node should the energy sphere be? */
var() float SphereHeight;

/** Whether to hold on to a link beam, similar to players and vehicles. */
var() bool bCatchLinkBeamEnd;

/** Whether the node base also holds on to a link beam. */
var() bool bCatchLinkBeamEndOnBase;

/** Whether players are blocked by the rotating energy sphere above an active node. */
var() bool bSphereBlocksPlayers;

/** Whether the construction event should be untriggered when the node is destroyed. */
var() bool bUntriggerActivationEvent;


/** Event to trigger when the red team completes the countdown. */
var(CountdownEvents) name RedCompletedEvent;
/** Event to trigger when the blue team completes the countdown. */
var(CountdownEvents) name BlueCompletedEvent;

/** Announcement to play when the node has finished construction. */
var(CountdownAnnouncements) array<TAnnouncement> BuiltAnnouncements;
/** Announcement to play when half of the node's countdown time has passed. */
var(CountdownAnnouncements) array<TAnnouncement> HalfTimeAnnouncements;
/** Announcement to play when only ten seconds of the countdown time are left. */
var(CountdownAnnouncements) array<TAnnouncement> TenSecondsLeftAnnouncements;
/** Announcement to play when the countdown has completed. */
var(CountdownAnnouncements) array<TAnnouncement> SuccessAnnouncements;
/** Announcement to play when the node was destroyed before the countdown completed. */
var(CountdownAnnouncements) array<TAnnouncement> DestroyedAnnouncements;


//=============================================================================
// Variables
//=============================================================================

// setup-specific properties
var ONSPowerCore OwnerCore;
var bool bIsStandalone;
var bool bNeverShielded;
var bool bNotShieldedIfIsolated;
var bool bKeepVehiclesWhenDestroyed;
var byte MinPlayerCount;
var array<Actor> RealForcedCloseActors;
var byte CountdownTime;
var bool bStopCountdownIfIsolated;
var bool bCountdownDamagesEnemyCore;

var name RealCompletedEvents[2];
var TAnnouncement RealBuiltAnnouncements[2];
var TAnnouncement RealHalfTimeAnnouncements[2];
var TAnnouncement RealTenSecondsLeftAnnouncements[2];
var TAnnouncement RealSuccessAnnouncements[2];
var TAnnouncement RealDestroyedAnnouncements[2];

var byte RemainingTime;
var HudBase.NumericWidget CountdownTimeWidget;

var bool bInitializing, bResetting;
var ONSSpecialLinkBeamCatcher SphereCatcher;
var ONSSpecialLinkBeamBaseCatcher BaseCatcher;

// Damage can reach the node directly and through its base catcher.
// Splash (HurtRadius) hits both with identical parameters in the same tick: the
// last call is remembered so the identical call through the other route is dropped.
var float SplashCheckTime;
var int SplashCheckDamage;
var Pawn SplashCheckInstigator;
var class<DamageType> SplashCheckDamageType;
var vector SplashCheckHitLocation;
var bool bSplashCheckFromCatcher;
// Set around TakeDamage calls that must skip IsDuplicateDamage: damage already checked
// by CatcherTakeDamage, and damage to the energy sphere, which stock nodes take on top
// of the base's, so it must neither be dropped nor drop base damage.
var bool bSkipDuplicateCheck;
// Last direct (non-splash) hit. Like stock nodes, which are excluded from the
// splash of a projectile that hits them directly, splash from the same
// instigator and damage type in the same tick is then dropped.
var float DirectHitTime;
var Pawn DirectHitInstigator;
var class<DamageType> DirectHitDamageType;
var ONSSpecialHudOverlay HudOverlay;
var ONSSpecialPowerLinkUpdater LinkUpdater;

var float LastVisiblityCheckTime;
var vector LastVisibilityCamLoc;
var bool bVisibilityCheckSuccess;


//=============================================================================
// Replication
//=============================================================================

replication
{
	reliable if (bNetDirty)
		bIsStandalone, CountdownTime, RemainingTime, RealBuiltAnnouncements, RealHalfTimeAnnouncements, RealTenSecondsLeftAnnouncements, RealSuccessAnnouncements, RealDestroyedAnnouncements;
}


simulated function ONSPowerCore ClosestTo(Actor A)
{
	local float Distance, BestDistance;
	local ONSPowerCore C, Best;
	local array<Actor> NodeCloseActors;
	local int i;

	if (Vehicle(A) != None && Vehicle(A).ParentFactory != None)
		return ClosestTo(Vehicle(A).ParentFactory); // pick closest node for factory instead

	for (i = 0; i < RealForcedCloseActors.Length; ++i) {
		if (RealForcedCloseActors[i] == A)
			return Self; // force using that node
	}

	BestDistance = VSize(A.Location - Location);
	Best = Self;

	for (C = NextCore; C != Self && C != None; C = C.NextCore) {
		if (ONSPowerNodeSpecial(C) != None)
			NodeCloseActors = ONSPowerNodeSpecial(C).RealForcedCloseActors;
		else if (ONSPowerCoreSpecial(C) != None)
			NodeCloseActors = ONSPowerCoreSpecial(C).RealForcedCloseActors;
		else
			NodeCloseActors.Length = 0;

		for (i = 0; i < NodeCloseActors.Length; ++i) {
			if (NodeCloseActors[i] == A)
				return C; // force using that node
		}

		Distance = VSize(A.Location - C.Location);
		if (Distance < BestDistance) {
			BestDistance = Distance;
			Best = C;
		}
	}

	return Best;
}


/**
Build the forced close actors list.
*/
simulated event BeginPlay()
{
	local Actor A;
	local int i;

	// build the actual forced close actors list
	for (i = ForcedCloseActors.Length - 1; i >= 0; --i) {
		if (ForcedCloseActors[i] == None)
			ForcedCloseActors.Remove(i, 1);
	}
	for (i = 0; i < ForcedCloseActorTags.Length; ++i) {
		if (ForcedCloseActorTags[i] == '')
			continue;

		foreach AllActors(class'Actor', A, ForcedCloseActorTags[i]) {
			ForcedCloseActors[ForcedCloseActors.Length] = A;
		}
	}
	RealForcedCloseActors = ForcedCloseActors;

	Super.BeginPlay();
}


/**
Set the damage capacity as specified by the mapper and adjust location offsets.
*/
simulated event PostBeginPlay()
{
	local vector Scale, HL, HN;

	if (Role == ROLE_Authority)
		LinkUpdater = class'ONSSpecialPowerLinkUpdater'.static.GetInstance(Level.Game);

	DamageCapacity         = NodeHealth;
	LinkHealMult           = LinkHealMultiplier;
	SeveredDamagePerSecond = IsolatedDamagePerSec;

	AIShootOffset  = (vect(0,0,1) * FMax(SphereHeight, 100.0)) >> Rotation;
	if (Trace(HL, HN, Location + AIShootOffset, Location + (vect(0,0,100) >> Rotation), true, vect(80,80,80)) != None) {
		// not enough room, reduce height
		SphereHeight = VSize(HL - Location);
		AIShootOffset = (vect(0,0,1) * FMax(SphereHeight, 100.0)) >> Rotation;
	}
	ShieldOffset = (ShieldOffset * (SphereHeight + 1.1 * class'ONSSpecialPowerNodeEnergySphere'.default.CollisionHeight) / (default.SphereHeight + 1.1 * class'ONSSpecialPowerNodeEnergySphere'.default.CollisionHeight)) >> Rotation;

	Super(ONSPowerCore).PostBeginPlay();

	EnergySphere = Spawn(class'ONSSpecialPowerNodeEnergySphere', self,, Location + AIShootOffset);
	Scale = Shield.DrawScale3D;
	Scale.Z *= (SphereHeight + 1.1 * EnergySphere.CollisionHeight) / (default.SphereHeight + 1.1 * EnergySphere.CollisionHeight);
	Shield.SetDrawScale3D(Scale);
	Skins = default.Skins;

	if (bCatchLinkBeamEnd) {
		// catcher for sphere
		SphereCatcher = EnergySphere.Spawn(class'ONSSpecialLinkBeamCatcher', Self);
		SphereCatcher.SetCollisionSize(EnergySphere.CollisionRadius, EnergySphere.CollisionHeight);
	}
	// Super(ONSPowerCore).PostBeginPlay() may already have called Reset(), which spawns it
	if (bCatchLinkBeamEndOnBase && BaseCatcher == None && Role == ROLE_Authority)
		SpawnBaseCatcher();
}


/**
Spawn the link beam catcher for the node base. Server only, clients get it by replication.
*/
function SpawnBaseCatcher()
{
	BaseCatcher = Spawn(class'ONSSpecialLinkBeamBaseCatcher', Self,, Location, Rotation);
	if (BaseCatcher != None)
		BaseCatcher.SetCollision(False, False); // enabled when constructing or active
}


/**
Whether damage arriving through the node itself (bFromCatcher=False) or through
its base catcher must be dropped, because the same hit already counted.
*/
final function bool IsDuplicateDamage(bool bFromCatcher, int Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> DamageType)
{
	local float Now, Dist;

	Now = Level.TimeSeconds;

	// the identical splash call already arrived through the other route
	if (SplashCheckTime == Now && bSplashCheckFromCatcher != bFromCatcher && SplashCheckHitLocation == HitLocation
		&& SplashCheckDamage == Damage && SplashCheckDamageType == DamageType && SplashCheckInstigator == InstigatedBy) {
		SplashCheckTime = -1;
		return true;
	}
	SplashCheckTime         = Now;
	SplashCheckDamage       = Damage;
	SplashCheckInstigator   = InstigatedBy;
	SplashCheckDamageType   = DamageType;
	SplashCheckHitLocation  = HitLocation;
	bSplashCheckFromCatcher = bFromCatcher;

	// HurtRadius passes Location - 0.5 * (CollisionHeight + CollisionRadius) * Dir,
	// which the node and its catcher share, so splash is recognized by that distance
	Dist = VSize(HitLocation - Location) - 0.5 * (CollisionHeight + CollisionRadius);
	if (Dist < 0.05 && Dist > -0.05)
		return DirectHitTime == Now && DirectHitDamageType == DamageType && DirectHitInstigator == InstigatedBy;

	DirectHitTime       = Now;
	DirectHitInstigator = InstigatedBy;
	DirectHitDamageType = DamageType;
	return false;
}


/**
Damage from the base catcher.
*/
function CatcherTakeDamage(int Damage, Pawn InstigatedBy, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	if (IsDuplicateDamage(True, Damage, InstigatedBy, HitLocation, DamageType))
		return;

	bSkipDuplicateCheck = True;
	TakeDamage(Damage, InstigatedBy, HitLocation, Momentum, DamageType);
	bSkipDuplicateCheck = False;
}


/**
Drop damage that already counted through the base catcher.
*/
function TakeDamage(int Damage, Pawn InstigatedBy, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	if (BaseCatcher != None && !bSkipDuplicateCheck && IsDuplicateDamage(False, Damage, InstigatedBy, HitLocation, DamageType))
		return;

	Super.TakeDamage(Damage, InstigatedBy, HitLocation, Momentum, DamageType);
}


/**
Whether this node has a regular health bar.
*/
simulated function bool HasHealthBar()
{
	if (HudOverlay == None) {
		// set up hud overlay
		HudOverlay = class'ONSSpecialHudOverlay'.static.GetInstance(Level.GetLocalPlayerController().MyHud);
		HudOverlay.Node = Self;
	}
	// fallback to default algorithm if hud overlay setup fails
	return HudOverlay == None && Super.HasHealthBar();
}


/**
Whether this node needs special health bar handling.
*/
simulated function bool HasSpecialHealthBar()
{
	// must ensure this node successfully set up its reference to the hud overlay
	return HudOverlay != None && CoreStage != 255;
}


/**
Returns the current countdown time as string or empty string if no countdown.
*/
simulated function string GetCountdownString()
{
	if (CoreStage == 0 && CountdownTime > 0)
		return string(RemainingTime);
}

/**
Draws additional radar labels for this node.
The screen location of the node is available through the HUDLocation variable.
*/
simulated function DrawRadarLabel(Canvas C, ONSHUDOnslaught Hud)
{
	local string CountdownString;
	local float XL, YL;

	if (CoreStage != 0 || CountdownTime == 0)
		return;

	CountdownString = string(RemainingTime);
	C.Font = Hud.GetConsoleFont(C);
	C.StrLen(CountdownString, XL, YL);
	C.DrawColor = Hud.GoldColor;
	C.SetPos(HudLocation.X - 0.5 * XL, HudLocation.Y);
	C.DrawTextClipped(CountdownString);
}


/**
Return this power node's special name.
*/
simulated function string GetHumanReadableName()
{
	local string NodeName;

	NodeName = Super.GetHumanReadableName();

	if (ObjectiveName != default.ObjectiveName) {
		// node has a custom name
		NodeName @= "(" $ ObjectiveName $ ")";
	}
	return NodeName;
}


/**
Adjust the free roaming energy emitter's location.
*/
simulated function CheckShield()
{
	local PlayerController PC;
	local int i;
	local vector BeamSpawnLocation;

	UpdateLocationName();

	if (NodeBeamEffect != None) {
		NodeBeamEffect.bHidden = !bShowNodeBeams;

		if (CoreStage != 0 || NodeBeamEffect.IsA('ONSNodeBeamRedEffect') && DefenderTeamIndex == 1 || NodeBeamEffect.IsA('ONSNodeBeamBlueEffect') && DefenderTeamIndex == 0)
			NodeBeamEffect.Destroy();
	}
	if (PoweredBy(1 - DefenderTeamIndex)) {
		Shield.bHidden = true;
		Shield.SetCollision(false);

		if (Level.NetMode != NM_DedicatedServer && bShowNodeBeams && CoreStage == 0 && NodeBeamEffect == None) {
			BeamSpawnLocation = Location + AIShootOffset;

			// ensure the beam starts right above the energy sphere
			if (bNodeBeamAlwaysUpright) {
				BeamSpawnLocation -= vect(0,0,370);
			}
			else {
				BeamSpawnLocation -= (vect(0,0,370) >> Rotation);
			}

			if (DefenderTeamIndex == 0)
				NodeBeamEffect = Spawn(class'ONSNodeBeamRedEffect',,, BeamSpawnLocation);
			else
				NodeBeamEffect = Spawn(class'ONSNodeBeamBlueEffect',,, BeamSpawnLocation);

			if (!bNodeBeamAlwaysUpright) {
				for (i = 0; i < NodeBeamEffect.Emitters.Length; ++i) {
					NodeBeamEffect.Emitters[i].CoordinateSystem = PTCS_Relative;
				}
			}
		}
	}
	else if (CoreStage != 0 && CoreStage != 2) {
		Shield.bHidden = true;
		Shield.SetCollision(false);
		if (NodeBeamEffect != None)
			NodeBeamEffect.Destroy();
	}
	else {
		Shield.bHidden = false;
		Shield.SetCollision(true);
		Shield.SetTeam(DefenderTeamIndex);
		if (NodeBeamEffect != None)
			NodeBeamEffect.Destroy();
	}

	if (Level.NetMode == NM_DedicatedServer || CoreStage != 4)
		return;

	PC = Level.GetLocalPlayerController();
	if (PC == None || PC.PlayerReplicationInfo == None || (!PC.PlayerReplicationInfo.bOnlySpectator && PC.PlayerReplicationInfo.Team == None))
		return;

	if (PoweredBy(PC.GetTeamNum())) {
		if (RoamingEnergy == None)
			RoamingEnergy = Spawn(class'ONSFreeRoamingEnergyEffect',self,, Location + (vect(0,0,-20) >> Rotation));
	}
	else if (RoamingEnergy != None) {
		RoamingEnergy.Kill();
		RoamingEnergy = None;
	}
}


function bool HealDamage(int Amount, Controller Healer, class<DamageType> DamageType)
{
	if (CoreStage == 4 || CoreStage == 1 || Health <= 0 || Amount <= 0 || Healer == None || !TeamLink(Healer.GetTeamNum()))
		return false;

	if (Health >= DamageCapacity) {
		if (Level.TimeSeconds - HealingTime < 0.5)
			PlaySound(HealedSound, SLOT_Misc, 5.0);

		return false;
	}

	Amount = Min(Amount * LinkHealMult, DamageCapacity - Health);
	Health += Amount;
	if (ONSPlayerReplicationInfo(Healer.PlayerReplicationInfo) != None)
		ONSPlayerReplicationInfo(Healer.PlayerReplicationInfo).AddHealBonus(float(Amount) / DamageCapacity * Score);

	NetUpdateTime = Level.TimeSeconds - 1;
	HealingTime = Level.TimeSeconds;
	LastHealedBy = Healer;

	if (NodeHealEffect == None) {
		NodeHealEffect = Spawn(class'ONSSpecialNodeHealEffect', self,, Location + AIShootOffset);
		NodeHealEffect.AmbientSound = HealingSound;
		if (Level.NetMode == NM_DedicatedServer)
			NodeHealEffect.LifeSpan = 5000.0;
	}

	Enable('Tick');

	return true;
}


/**
Don't disable if unconnected stanalone node and start active if prime node
directly connected to either power core, but not both.
*/
event SetInitialState()
{
	local ONSOnslaughtGame Game;

	if (bIsStandalone) {
		// ensure always enabled
		Game = ONSOnslaughtGame(Level.Game);
		if (bResetting && (LinkedNodes.Length == 0 || LinkedNodes.Length == 1 && LinkedNodes[0] == Name)) {
			// at round restart and when loading powerlink setup
			PowerLinks[0] = Self; // hack to prevent the node from disabling itself
		}
		else if (!bResetting && (PowerLinks.Length == 0 || PowerLinks.Length == 1 && PowerLinks[0] == Self)) {
			// when designing powerlink setup
			PowerLinks[0] = Self; // hack to prevent the node from disabling itself
		}
		else if (PowerLinks.Length > 1 && PowerLinks[0] == Self)
			PowerLinks.Remove(0, 1);
	}
	else {
		if (PowerLinks.Length > 0 && PowerLinks[0] == Self)
			PowerLinks.Remove(0, 1);
	}

	if (OwnerCore != None) {
		DefenderTeamIndex = OwnerCore.DefenderTeamIndex;
		bStartNeutral = False;
	}
	else {
		bStartNeutral = True;
	}

	bInitializing = True;
	Disable('Tick');

	InitialState = '';

	if (PowerLinks.length == 0 || MinPlayerCount > class'ONSSpecialPowerLinkUpdater'.static.GetNumPlayers(Level.Game)) {
		CoreStage = 255;
		PowerCoreDisabled();
		InitialState = 'DisabledCore';
	}
	else if (bStartNeutral) {
		CoreStage = 4;
		PowerCoreNeutral();
		InitialState = 'NeutralCore';
	}
	else {
		CoreStage = 0;
		PowerCoreActive();
	}

	Super(DestroyableObjective).SetInitialState();
	bInitializing = False;
}


/**
Ensure standalone nodes are displayed on the radar clientsidely.
*/
simulated event PostNetReceive()
{
	local PlayerController PC;

	PC = Level.GetLocalPlayerController();
	if (PC != None && ONSHUDOnslaught(PC.MyHud) != None) {
		if (bIsStandalone && PowerLinks.Length == 0)
			PowerLinks[0] = Self;
		else if (!bIsStandalone && (PowerLinks.Length > 0 && PowerLinks[0] == Self))
			PowerLinks.Remove(0, 1);
	}
	Super.PostNetReceive();
}


/**
Return whether there is a direct connection between this node
and the specified team's power core.
*/
function bool ConnectedToPowerCore(int TeamIndex)
{
	local ONSOnslaughtGame Game;
	local ONSPowerCore Core;

	Game = ONSOnslaughtGame(Level.Game);
	if (Game == None)
		return false;

	if (Game.PowerCores.Length == 0) {
		log(">>>> YOU FORGOT TO REBUILD PATHS!");
		return false;
	}

	Core = Game.PowerCores[Game.FinalCore[TeamIndex]];
	return ShouldLinkTo(Core) || Core != None && Core.ShouldLinkTo(Self);
}


/**
During reset only linked node names should be checked,
not actually linked power nodes.
*/
function Reset()
{
	if (bCatchLinkBeamEnd && SphereCatcher == None && EnergySphere != None) {
		// respawn catcher for sphere, since it was destroyed for some reason
		SphereCatcher = EnergySphere.Spawn(class'ONSSpecialLinkBeamCatcher', Self);
		SphereCatcher.SetCollisionSize(EnergySphere.CollisionRadius, EnergySphere.CollisionHeight);
	}
	if (bCatchLinkBeamEndOnBase && BaseCatcher == None)
		SpawnBaseCatcher(); // respawn catcher for base, since it was destroyed for some reason
	bResetting = True;
	Super.Reset();
	bResetting = False;
}


/**
Only broadcast isolated message if not standalone.
*/
function Sever()
{
	// ensure node really is isolated and not standalone or linked to standalone node
	LinkUpdater.UpdateSeveredNodes();

	if (bSevered && Level.Game.ResetCountDown <= 0 && !Level.Game.bGameEnded) {
		if (CoreStage != 0 || CountdownTime == 0)
			SetTimer(1.0, True);
		if (DefenderTeamIndex < 2)
			BroadcastLocalizedMessage(class'ONSOnslaughtMessage', 27 + DefenderTeamIndex);
	}
}


/**
Overridden so it doesn't disable the countdown timer.
*/
function Unsever()
{
	if (CoreStage != 0 || CountdownTime == 0)
		Super.UnSever();
}


/**
Always consider as powered by both teams if standalone. Potentially allow the
enemy team to attack the node even if it is actually unpowered.
*/
simulated function bool PoweredBy(byte Team)
{
	return bIsStandalone || bNeverShielded && DefenderTeamIndex < 2 || bSevered && bNotShieldedIfIsolated && CoreStage != 4 || Super.PoweredBy(Team);
}


/**
Prevent instant destruction when constructing a standalone node and spawn the construction starting effect.
*/
simulated function PowerCoreReconstitution()
{
	local ONSVehicle V;

	if (Level.NetMode != NM_DedicatedServer) {
		if (RoamingEnergy != None)
			RoamingEnergy.Destroy();

		if (DefenderTeamIndex == 0)
			Spawn(class'ONSRedEnergyEffect', self,, Location + (vect(0,0,-20) >> Rotation));
		else
			Spawn(class'ONSBlueEnergyEffect', self,, Location + (vect(0,0,-20) >> Rotation));
	}

	if (bKeepVehiclesWhenDestroyed) {
		foreach DynamicActors(class'ONSVehicle', V) {
			if (V.bTeamLocked && V.Team != DefenderTeamIndex && V.Health > 0 && ClosestTo(V) == self)
				V.Destroy();
		}
	}

	if (bIsStandalone)
		bSevered = False;
}


simulated function PowerCoreConstructing()
{
	Super.PowerCoreConstructing();

	if (bCatchLinkBeamEnd) {
		EnergySphere.SetCollision(False);
		SphereCatcher.SetCollision(True, bSphereBlocksPlayers);
	}
	else {
		EnergySphere.SetCollision(True, bSphereBlocksPlayers);
	}
	if (BaseCatcher != None)
		BaseCatcher.SetCollision(True, False);
}


/**
Delay activating the power node until after the resetting
and potential side swapping has finished.
*/
simulated function PowerCoreActive()
{
	local Actor A;
	local int i;
	local ONSVehicleFactory VF;

	bHidden = False;
	AmbientSound = ActiveSound;

	// ensure prime nodes start with full health after reset
	if (bInitializing)
		Health = DamageCapacity;

	// Update Visuals
	if (Level.NetMode != NM_DedicatedServer) {
		if (RoamingEnergy != None)
			RoamingEnergy.Destroy();

		if (ExplosionEffect != None)
			ExplosionEffect.Destroy();

		if (DefenderTeamIndex == 0)
			Skins = RedActiveSkins;
		else
			Skins = BlueActiveSkins;

		// Update shield
		if (Shield != None)
			Shield.SetTeam(DefenderTeamIndex);

		UpdateTeamBanners();

		PlaySound(ConstructedSound, SLOT_Misc, 5.0);
	}

	if (Role == ROLE_Authority) {
		NotifyUpdateLinks();
		Scorers.length = 0;

		// Update Nearby Powered Actors
		for (i = 0; i < CloseActors.Length; i++) {
			A = CloseActors[i];

			// Update any vehicle factories in the power radius to be owned by the controlling team
			VF = ONSVehicleFactory(A);
			if (VF != None) {
				if (bInitializing)
					InitialState = 'DelayActivateVehicleFactories';
				else
					VF.Activate(DefenderTeamIndex);
			}

			// Update any playerstarts in the power radius to the be owned by the controlling team
			else if (A.IsA('PlayerStart')) {
				PlayerStart(A).TeamNumber = DefenderTeamIndex;
				PlayerStart(A).bEnabled = True;
			}

			// Enable any turrets in the power radius
			else if (A.IsA('ONSStationaryWeaponPawn')) {
				ONSStationaryWeaponPawn(A).bPowered = True;
				ONSStationaryWeaponPawn(A).SetTeamNum(DefenderTeamIndex);
				ONSStationaryWeaponPawn(A).PrevTeam = DefenderTeamIndex;
			}
		}
	}

	UpdateLinkState(Self);

	if (EnergySphere != None) {
		EnergySphere.bHidden = False;
		if (bCatchLinkBeamEnd) {
			EnergySphere.SetCollision(False, False);
			SphereCatcher.SetCollision(True, bSphereBlocksPlayers);
		}
		else {
			EnergySphere.SetCollision(True, bSphereBlocksPlayers);
		}
		if (BaseCatcher != None)
			BaseCatcher.SetCollision(True, False);
		if (Level.NetMode != NM_DedicatedServer) {
			if (DefenderTeamIndex == 0)
				EnergySphere.Skins = EnergySphere.RedActiveSkins;
			else
				EnergySphere.Skins = EnergySphere.BlueActiveSkins;
		}
	}
}


simulated function PowerCoreNeutral()
{
	Super.PowerCoreNeutral();

	if (bCatchLinkBeamEnd) {
		SphereCatcher.SetCollision(False, False);
	}
	if (BaseCatcher != None)
		BaseCatcher.SetCollision(False, False);
}


simulated function PowerCoreDisabled()
{
	Super.PowerCoreDisabled();

	if (SphereCatcher != None)
		SphereCatcher.SetCollision(False, False);
	if (BaseCatcher != None)
		BaseCatcher.SetCollision(False, False);
}


/**
Untrigger the activation event, if desired.
*/
function DisableObjective(Pawn Causer)
{
	local PlayerReplicationInfo PRI;

	if (bUntriggerActivationEvent && CoreStage == 0) {
		if (DefenderTeamIndex == 0)
			UntriggerEvent(RedActivationEventName, Self, Causer);
		else if (DefenderTeamIndex == 1)
			UntriggerEvent(BlueActivationEventName, Self, Causer);
	}
	if (CoreStage != 5) {
		if (Causer != None)
			PRI = Causer.PlayerReplicationInfo;
		else if (DelayedDamageInstigatorController != None)
			PRI = DelayedDamageInstigatorController.PlayerReplicationInfo;

		if (CountdownTime == 0)
			BroadcastLocalizedMessage(class'ONSOnslaughtMessage', DestructionMessageIndex + DefenderTeamIndex, PRI);
		else
			BroadcastLocalizedMessage(class'ONSSpecialCountdownNodeMessage', 40 + DefenderTeamIndex,,, Self);

		if (bAccruePoints) {
			Level.Game.ScoreObjective(PRI, 0);
		}
		else {
			if (CoreStage == 0)
				ShareScore(Score, DestroyedEvent[DefenderTeamIndex]);
			else
				ShareScore(Score, DestroyedEvent[2 + DefenderTeamIndex]);
		}
	}

	CoreStage = 1;
	TriggerEvent(DestroyedEventName, self, None);

	PowerCoreDestroyed();

	UnrealMPGameInfo(Level.Game).ObjectiveDisabled(Self);
	UnrealMPGameInfo(Level.Game).FindNewObjectives(Self);
	TriggerEvent(Event, Self, Causer);
}


/**
Overridden to adjust explosion effect offset.
*/
simulated function PowerCoreDestroyed()
{
	Health = 0;

	EnergySphere.bHidden = True;
	EnergySphere.SetCollision(False, False);
	if (bCatchLinkBeamEnd) {
		SphereCatcher.SetCollision(False, False);
	}
	if (BaseCatcher != None)
		BaseCatcher.SetCollision(False, False);

	if (Level.NetMode != NM_DedicatedServer) {
		PlaySound(DestroyedSound, SLOT_Misc, 5.0);
		Spawn(class'ONSSmallVehicleExplosionEffect',self,, Location + (vect(0,0,200) * SphereHeight / default.SphereHeight >> Rotation));
	}

	if (Role == ROLE_Authority) {
		NetUpdateTime = Level.TimeSeconds - 1;
		Scorers.Length = 0;
		UpdateCloseActors();
		NotifyUpdateLinks();
		DefenderTeamIndex = 2;
		GotoState('DestroyedCore');
	}

	UpdateLinkState(Self);
}


function UpdateCloseActors()
{
	local int i;
	local Actor A;
	local ONSVehicle V;

	for (i = 0; i < CloseActors.Length; i++) {
		A = CloseActors[i];
		// Disable any playerstarts in the power radius
		if (A.IsA('PlayerStart'))
			PlayerStart(A).bEnabled = False;

		// Disable any vehicle factories in the power radius
		if (A.IsA('ONSVehicleFactory'))
			ONSVehicleFactory(A).Deactivate();

		// Disable any turrets in the power radius
		if (A.IsA('ONSStationaryWeaponPawn') && !bFinalCore) {
			ONSStationaryWeaponPawn(A).bPowered = False;
			ONSStationaryWeaponPawn(A).KDriverLeave(True);
			ONSStationaryWeaponPawn(A).Team = 255;
		}
	}
	if (!bKeepVehiclesWhenDestroyed) {
		foreach DynamicActors(class'ONSVehicle', V) {
			if (V.bTeamLocked && V.Health > 0 && ClosestTo(V) == self)
				V.Destroy();
		}
	}
}


/**
Overridden to implement countdown node functionality.
*/
event Timer()
{
	local Pawn ConstructorPawn;

	if (Level.Game.ResetCountdown > 0 || Level.Game.bGameEnded)
		return;

	if (CountdownTime > 0 && (!bSevered || !bStopCountdownIfIsolated) && CoreStage == 0 && RemainingTime > 0) {
		RemainingTime--;
		NetUpdateTime = Level.TimeSeconds - 1;

		if (RemainingTime == 0) {
			BroadcastLocalizedMessage(class'ONSSpecialCountdownNodeMessage', 30 + DefenderTeamIndex,,, self);

			// clear constructor if player changed teams
			if (Constructor != None) {
				if (Constructor.GetTeamNum() != DefenderTeamIndex)
					Constructor = None;
				else
					ConstructorPawn = Constructor.Pawn;
			}

			CoreStage = 1;
			AmbientSound = None;
			Health = 0;

			Scorers.length = 0;
			UpdateCloseActors();
			NotifyUpdateLinks();

			if (DefenderTeamIndex < ArrayCount(RealCompletedEvents))
				TriggerEvent(RealCompletedEvents[DefenderTeamIndex], self, ConstructorPawn);

			DefenderTeamIndex = 2;
			GotoState('DestroyedCore');

			UpdateLinkState(Self);

			UnrealMPGameInfo(Level.Game).ObjectiveDisabled(Self);
			UnrealMPGameInfo(Level.Game).FindNewObjectives(Self);
		}
		else if (RemainingTime == CountdownTime / 2)
			BroadcastLocalizedMessage(class'ONSSpecialCountdownNodeMessage', 10 + DefenderTeamIndex,,, self);
		else if (RemainingTime == 10)
			BroadcastLocalizedMessage(class'ONSSpecialCountdownNodeMessage', 20 + DefenderTeamIndex,,, self);
	}

	if (CoreStage != 4 && bSevered)
		TakeDamage(SeveredDamagePerSecond, None, vect(0,0,0), vect(0,0,0), None);

	if (CoreStage == 4 || !bSevered && CoreStage != 0)
		SetTimer(0.0, False);
}


/**
Walking onto the node doesn't always send Bump: if the move lands the player
on the node from less than 2 units above it, the engine skips Bump but still
makes the node the player's base. Attach is always sent when that happens.
*/
state NeutralCore
{
	event Attach(Actor Other)
	{
		local Pawn P;

		// Only start construction here. When Bump also fired in the same move,
		// the node has already left NeutralCore and this event isn't called.
		// Leaving out the "not powered" case stops that message showing twice.
		P = Pawn(Other);
		if (P != None && PoweredBy(P.GetTeamNum()))
			Bump(Other);
	}
}


/**
Overridden to implement countdown functionality.
*/
state Reconstruction
{
	event Timer()
	{
		if (bSevered) {
			Global.Timer();
			return;
		}
		if (Level.TimeSeconds < LastAttackTime + 1.0)
			return;

		NetUpdateTime = Level.TimeSeconds - 1;

		ConstructionTimeElapsed += 1.0;
		Health += (1.0 / ConstructionTime) * DamageCapacity;

		if (Health > DamageCapacity) {
			RemainingTime = CountdownTime;
			if (CountdownTime > 0)
				SetTimer(1.0, True); // start countdown
			Health = DamageCapacity;
			CoreStage = 0;
			if (DefenderTeamIndex == 1)
				TriggerEvent(BlueActivationEventName, self, None);
			else
				TriggerEvent(RedActivationEventName, self, None);
			PowerCoreActive();
			if (CountdownTime == 0)
				BroadcastLocalizedMessage(class'ONSOnslaughtMessage', 2 + DefenderTeamIndex);
			else
				BroadcastLocalizedMessage(class'ONSSpecialCountdownNodeMessage', DefenderTeamIndex,,, Self);
			if (Constructor != None && Constructor.PlayerReplicationInfo != None) {
				Constructor.AwardAdrenaline(Score);
				Level.Game.ScoreObjective(Constructor.PlayerReplicationInfo, float(Score) / 2.0);
				Level.Game.ScoreEvent(Constructor.PlayerReplicationInfo, float(Score) / 2.0, ConstructedEvent[DefenderTeamIndex]);
			}
			UnrealMPGameInfo(Level.Game).FindNewObjectives(self);
			GotoState('');
		}
	}
}


/**
Delays activation of vehicle factories until
ONSOnslaughtGame.MatchInProgress.Timer() has returned.
*/
state DelayActivateVehicleFactories
{
	function ActivateVehicleFactories()
	{
		local ONSVehicleFactory VF;
		local int i;

		// Update Nearby Powered Actors
		for (i = 0; i < CloseActors.Length; i++) {
			VF = ONSVehicleFactory(CloseActors[i]);

			// Update any vehicle factories in the power radius to be owned by the controlling team
			if (VF != None)
				VF.Activate(DefenderTeamIndex);
		}
	}

Begin:
	if (CoreStage == 0)
		ActivateVehicleFactories();
	GotoState('');
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     NodeHealth=2000
     IsolatedDamagePerSec=30
     LinkHealMultiplier=1.000000
     SphereHeight=370.000000
     bCatchLinkBeamEnd=True
     bCatchLinkBeamEndOnBase=True
     bSphereBlocksPlayers=True
     bUntriggerActivationEvent=True
     BuiltAnnouncements(0)=(AnnouncementSound=Sound'OnslaughtSpecials2.Announcements.A_StatusAnnouncer_RedControlsTheCountdownNode',AnnouncementText="Red Controls the Countdown Node!")
     BuiltAnnouncements(1)=(AnnouncementSound=Sound'OnslaughtSpecials2.Announcements.A_StatusAnnouncer_BlueControlsTheCountdownNode',AnnouncementText="Blue Controls the Countdown Node!")
     SuccessAnnouncements(0)=(AnnouncementText="Red Countdown Node Completed!")
     SuccessAnnouncements(1)=(AnnouncementText="Blue Countdown Node Completed!")
     DestroyedAnnouncements(0)=(AnnouncementSound=Sound'OnslaughtSpecials2.Announcements.A_StatusAnnouncer_CountdownNodeDestroyed',AnnouncementText="Countdown Node Destroyed")
     bStopCountdownIfIsolated=True
     ShieldClass=Class'OnslaughtSpecials2.ONSSpecialPowerNodeShield'
     ObjectiveName=""
     SurfaceType=EST_Metal
}
