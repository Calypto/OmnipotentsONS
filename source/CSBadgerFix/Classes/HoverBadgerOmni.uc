//=============================================================================
// HoverBadgerOmni.
// Moved here from the maps' myLevel copies, minus the HoverbadgerUseTrigger that followed
// every Hoverbadger around with a Tick + SetLocation.
//
// That trigger was needed because the original mesh has its origin 1 unit below the hull. Parked
// on flat ground, the origin was in the floor, so everything that traces to Location failed:
// entering with the use key (PlayerController.ServerUse) and splash damage (HurtRadius).
// HoverBadger_Fixed.ukx is MoreBadgers_Anim's HoverBadgerCollision with the origin moved up
// 53 units, to the middle of the hull. All offsets below are relative to the new origin.
//=============================================================================
class HoverBadgerOmni extends ONSHoverBike;

#exec OBJ LOAD FILE=Animations\HoverBadger_Fixed.ukx PACKAGE=CSBadgerFix

var vector OriginOffset; // New origin relative to the original one

// Vehicle factories are placed for the original origin, so move up to match.
// Karma has already placed the body at this point, so it needs to be initialized again.
simulated event PreBeginPlay()
{
	Super.PreBeginPlay();

	if (Role == ROLE_Authority && !bDeleteMe)
	{
		SetPhysics(PHYS_None);
		SetLocation(Location + (OriginOffset >> Rotation));
		KarmaParams(KParams).bKStayUpright = true; // Cleared when leaving PHYS_Karma
		SetPhysics(PHYS_Karma);
	}
}

// Roads? Where we're going, we don't need... roads. >:O
simulated event PostNetBeginPlay()
{
	local Rotator RotateMe;

	Super.PostNetBeginPlay();

	RotateMe.Roll = 16384;

	SetBoneRotation('LeftFrontTIRE', RotateMe);
	SetBoneRotation('LeftRearTIRE', RotateMe);
	SetBoneRotation('RightFrontTIRE', RotateMe);
	SetBoneRotation('RightRearTIRE', RotateMe);
}

// The wreck mesh is made for the original origin, so shift it. Don't move the vehicle instead:
// Karma uses the vehicle mesh's collision boxes for the wreck, and they would end up in the floor.
simulated event DestroyAppearance()
{
	Super.DestroyAppearance();

	// Traces prefer Mesh over StaticMesh, and PrePivot moves Mesh the other way.
	LinkMesh(None);
	PrePivot = OriginOffset;
}

// Jump only. Ducking is not supported, and alt-fire is used for zoom.
// Called every Tick, so do the cheap checks before looking at the repulsors.
// This also does what ONSHoverBike.Tick() does when DoBikeJump changes, because that would spawn
// the Manta's jump effect.
simulated function CheckJumpDuck()
{
	local KarmaParams KP;
	local Emitter JumpEffect;
	local int i;

	// Someone else's jump, or the server's confirmation of our own
	if (DoBikeJump != OldDoBikeJump)
	{
		OldDoBikeJump = DoBikeJump;
		JumpCountdown = JumpDuration;
		if (Controller != Level.GetLocalPlayerController() && EffectIsRelevant(Location, false))
		{
			JumpEffect = Spawn(class'ONSHoverBadgerJumpEffect');
			if (JumpEffect != None)
				JumpEffect.SetBase(Self);
		}
	}

	if (Rise <= 0 || JumpCountdown > 0.0 || Level.TimeSeconds - JumpDelay < LastJumpTime)
		return;

	// Can only start a jump when in contact with the ground.
	KP = KarmaParams(KParams);
	for (i = 0; i < KP.Repulsors.Length; i++)
		if (KP.Repulsors[i] != None && KP.Repulsors[i].bRepulsorInContact)
			break;
	if (i >= KP.Repulsors.Length)
		return;

	PlaySound(JumpSound,,1.0);

	if (Role == ROLE_Authority)
	{
		DoBikeJump = !DoBikeJump;
		OldDoBikeJump = DoBikeJump;
		JumpCountdown = JumpDuration;
	}

	if (Level.NetMode != NM_DedicatedServer)
	{
		JumpEffect = Spawn(class'ONSHoverBadgerJumpEffect');
		if (JumpEffect != None)
			JumpEffect.SetBase(Self);
		ClientPlayForceFeedback(JumpForce);
	}

	if (AIController(Controller) != None)
		Rise = 0;

	LastJumpTime = Level.TimeSeconds;
}

// Allow zooming on alt-fire.
function AltFire(optional float F)
{
	local PlayerController PC;

	PC = PlayerController(Controller);
	if (PC == None)
		return;

	bWeaponIsAltFiring = true;
	PC.ToggleZoomWithMax(0.4);
}

function ClientVehicleCeaseFire(bool bWasAltFire)
{
	local PlayerController PC;

	if (!bWasAltFire)
	{
		Super.ClientVehicleCeaseFire(bWasAltFire);
		return;
	}

	PC = PlayerController(Controller);
	if (PC == None)
		return;

	bWeaponIsAltFiring = false;
	PC.StopZoom();
}

simulated function ClientKDriverLeave(PlayerController PC)
{
	Super.ClientKDriverLeave(PC);

	bWeaponIsAltFiring = false;
	PC.EndZoom();
}

defaultproperties
{
     OriginOffset=(Z=53.000000)
     JumpForceMag=75.000000
     DuckForceMag=175.000000
     BikeDustOffset(0)=(X=32.000000,Y=32.000000,Z=-43.000000)
     BikeDustOffset(1)=(X=32.000000,Y=-32.000000,Z=-43.000000)
     BikeDustOffset(2)=(X=-32.000000,Y=32.000000,Z=-43.000000)
     BikeDustOffset(3)=(X=-32.000000,Y=-32.000000,Z=-43.000000)
     JumpSound=Sound'ONSVehicleSounds-S.HoverBike.HoverBikeJump03'
     ThrusterOffsets(0)=(X=95.000000,Z=-43.000000)
     ThrusterOffsets(1)=(X=-10.000000,Y=80.000000,Z=-43.000000)
     ThrusterOffsets(2)=(X=-10.000000,Y=-80.000000,Z=-43.000000)
     HoverCheckDist=45.000000
     MaxYawRate=1.200000
     DriverWeapons(0)=(WeaponClass=Class'CSBadgerFix.HoverBadgerTurret',WeaponBone="TurretSpawn")
     RedSkin=Texture'Badger_Tex.Badger.BadgerRed'
     BlueSkin=Texture'Badger_Tex.Badger.BadgerBlue'
     IdleSound=Sound'ONSVehicleSounds-S.HoverBike.HoverBikeIdle'
     DestroyedVehicleMesh=StaticMesh'Badger_SM.Wreck.BadgerWreck_Hull'
     DestructionEffectClass=Class'CSBadgerFix.HoverBadgerDeath'
     DisintegrationEffectClass=Class'CSBadgerFix.ONSVehDeathHoverBadger'
     DisintegrationHealth=-100.000000
     DestructionLinearMomentum=(Min=400000.000000,Max=250000.000000)
     DestructionAngularMomentum=(Min=150.000000,Max=100.000000)
     DamagedEffectOffset=(X=50.000000,Y=-25.000000,Z=-43.000000)
     DamagedEffectScale=1.200000
     HeadlightCoronaOffset(0)=(X=81.000000,Y=-15.000000,Z=5.000000)
     HeadlightCoronaOffset(1)=(X=81.000000,Y=15.000000,Z=5.000000)
     HeadlightCoronaMaxSize=90.000000
     HeadlightProjectorMaterial=Texture'VMVehicles-TX.NEWprvGroup.PRVprojector'
     HeadlightProjectorOffset=(X=130.000000,Z=-38.000000)
     HeadlightProjectorRotation=(Pitch=-1000)
     HeadlightProjectorScale=0.650000
     bDrawDriverInTP=False
     DrivePos=(X=-10.000000,Z=-43.000000)
     ExitPositions(0)=(Y=300.000000,Z=47.000000)
     ExitPositions(1)=(Y=-300.000000,Z=47.000000)
     ExitPositions(2)=(X=350.000000,Z=47.000000)
     ExitPositions(3)=(X=-350.000000,Z=47.000000)
     ExitPositions(4)=(X=-350.000000,Z=-153.000000)
     ExitPositions(5)=(X=350.000000,Z=-153.000000)
     ExitPositions(6)=(Y=300.000000,Z=-153.000000)
     ExitPositions(7)=(Y=-300.000000,Z=-153.000000)
     EntryRadius=190.000000
     FPCamPos=(X=-20.000000,Z=107.000000)
     TPCamLookat=(Z=47.000000)
     TPCamWorldOffset=(Z=100.000000)
     VehiclePositionString="in a HoverBadger )o("
     VehicleNameString="HoverBadger )o("
     HornSounds(0)=Sound'Badger_Sound.BadgerHorn'
     HealthMax=400.000000
     Health=400
     Mesh=SkeletalMesh'CSBadgerFix.HoverBadgerCollision'
     Begin Object Class=KarmaParamsRBFull Name=KParams0
         KInertiaTensor(0)=1.300000
         KInertiaTensor(3)=4.000000
         KInertiaTensor(5)=4.500000
         KCOMOffset=(Z=-1.060000)
         KLinearDamping=0.150000
         KAngularDamping=0.000000
         KStartEnabled=True
         bHighDetailOnly=False
         bClientOnly=False
         bKDoubleTickRate=True
         bKStayUpright=True
         bKAllowRotate=True
         bDestroyOnWorldPenetrate=True
         bDoSafetime=True
         KFriction=0.500000
         KImpactThreshold=700.000000
     End Object
     KParams=KarmaParamsRBFull'CSBadgerFix.HoverBadgerOmni.KParams0'
}
