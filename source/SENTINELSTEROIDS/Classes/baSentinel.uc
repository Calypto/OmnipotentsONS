//=============================================================================
// Sentinel - Base class for automatic sentry turrets.
// I think I need to buy a book on vector maths for doing this sort of thing.
// http://come.to/MrEvil
//=============================================================================
class baSentinel extends Pawn
	abstract;

#EXEC OBJ LOAD FILE=XGameShaders.utx

var float CurrentYawSpeed, CurrentPitchSpeed;
var() float YawSpeed, PitchSpeed;
var() float MaxPitch, MinPitch;
var float DesiredYaw, DesiredPitch;
var rotator CurrentAim;

var() float AimAhead;
var() float MaxAimError;
var() float HearingAdjustment;
var() float SensorAngle;
var() int AmmoCost;

var() class<xPawnGibGroup> GibGroupClass;
var() Material DamageOverlay;
var() float DamageOverlayTime;
var() Sound DamageSounds[4];
var ShadowProjector PlayerShadow;
var() vector ShadowDir;

var() sound AquiredSound;
var() sound ActivateSound;

var Pawn Target;
var Controller InstigatorController;
var byte MuzFlashCount, LastFlashCount;

var Decoration TeamMarker;
var vector TeamMarkerOffset;
var bool bDied, bForceDeath;

var baSentinelUpgrade Upgrade; //More power!
var baSentinelWeapon SWeapon; //The bit that does the actual firing.
var class<baSentinelWeapon> DefaultWeaponClass; //Starting weapon.
var() vector CentreOffset; //Where the visual centre of the model is, for positioning things like thebaShield sphere.

var bool bIsInvasion;

var bool bWasBased;

replication
{
	reliable if(Role == ROLE_Authority)
		Target, Upgrade, SWeapon, InstigatorController, bIsInvasion;

	unreliable if(Role == ROLE_Authority)
		CurrentAim, DesiredYaw, DesiredPitch, MuzFlashCount;
}

event PreBeginPlay(){}
function DropToGround(){}
function AddVelocity(vector NewVelocity){}

simulated function PostBeginPlay()
{
	SetRotation(rot(0, 0, 0));

	if(Role < ROLE_Authority)
		return;

	SpawnTime = Level.TimeSeconds;

	if(ControllerClass != None && Controller == None)
		Controller = spawn(ControllerClass);

	Skins[0] = FinalBlend'XGameShaders.PlayerShaders.InvisFinal';
	RepSkin = Skins[0];

	if(string(Level.GetGameClass()) ~= "SkaarjPack.Invasion")
		bIsInvasion = true;
}

//Set up instigator and team stuff.
function InitializeFor(Pawn Placer)
{
	if(Placer == None || Placer.Controller == None || Placer.Controller.PlayerReplicationInfo == None || Controller == None)
	{
		Destroy();
		return;
	}

	Instigator = Placer;
	InstigatorController = Placer.Controller;
	Controller.Possess(self);

	if(SWeapon == None && DefaultWeaponClass != None)
		CreateUpgrade(DefaultWeaponClass);
}

//So the Sentinel's team is easily visible.
simulated function SetTeamMarker()
{
	local PlayerReplicationInfo OwnerPRI;

	if(Role == ROLE_Authority && !Level.Game.bGameEnded)
	{
		//A destroyed owner is only None'd by ULevel::CleanupDestroyed (can take minutes), so check bDeleteMe too.
		if(InstigatorController != None && !InstigatorController.bDeleteMe)
			OwnerPRI = InstigatorController.PlayerReplicationInfo;

		if(Controller == None || OwnerPRI == None || OwnerPRI.Team != PlayerReplicationInfo.Team)
		{
			Died(None, None, Location);
			return;
		}

		if(OwnerPRI.bOutOfLives)
		{
			//Don't allow sentinels to hang around for more than a minute after a player is out.
			if(bIsInvasion)
			{
				if(TimerRate <= 0)
					SetTimer(60, false);

				return;
			}

			//In all other gametypes, immediately kill Sentinels when their owner has run out of lives.
			Died(None, None, Location);
			return;
		}
	}

	if(TeamMarker != None || PlayerReplicationInfo == None || PlayerReplicationInfo.Team == None)
		return;

	if(bIsInvasion)
		return;

	if(SWeapon != None)
		SWeapon.TeamIndex = PlayerReplicationInfo.Team.TeamIndex;

	if(Level.NetMode == NM_DedicatedServer)
		return;

	if(TeamMarker == None)
	{
		TeamMarker = Spawn(class'PlayerLight',,, Location + TeamMarkerOffset);
		TeamMarker.SetBase(self);
	}

	if(PlayerReplicationInfo.Team.TeamIndex == 0)
		TeamMarker.Texture = Texture'RedMarker_t';
	else
		TeamMarker.Texture = Texture'BlueMarker_t';
}

function Timer()
{
	if(Level.Game.bGameEnded)
		return;

	if(bForceDeath || InstigatorController == None || InstigatorController.bDeleteMe
		|| InstigatorController.PlayerReplicationInfo == None || InstigatorController.PlayerReplicationInfo.bOutOfLives)
		Died(None, None, Location);
}

simulated function String GetHumanReadableName()
{
	if(PlayerReplicationInfo != None)
		return PlayerReplicationInfo.PlayerName$"'s baSentinel";

	return "baSentinel";
}

simulated function rotator GetViewRotation()
{
	return CurrentAim;
}

//Kill Sentinels when round resets in BR, otherwise they get forcibly moved to a playerstart.
function PlayTeleportEffect(bool bOut, bool bSound)
{
	bForceDeath = true;
	SetTimer(0.1, false);
}

//Attack as whatever pawn the owner controls right now (on foot, vehicle, turret), so the hit is credited to them:
//the pawn that placed the Sentinel loses its Controller as soon as the owner enters a vehicle or dies.
//With no pawn (owner dead) the Sentinel is its own instigator; GetKillerController() then gives the owner the kill.
//Owner-gone deaths are handled by SetTeamMarker every tick; calling Died from here re-entered Died() (double Upgrade.Died).
function RenewInstigator()
{
	local Pawn P;

	if(InstigatorController != None)
		P = InstigatorController.Pawn;

	if(P == None)
		P = self;

	Instigator = P;
}

//Kills made with the Sentinel itself as instigator belong to its owner.
function Controller GetKillerController()
{
	if(InstigatorController != None)
		return InstigatorController;

	return Controller;
}

event TakeDamage(int Damage, Pawn EventInstigator, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	if(Role < ROLE_Authority || bTearOff || Health <= 0)
		return;

	//Ion Cannon are wimpy, so give them a little help.
	if(DamageType == class'DamTypeIonBlast')
		Damage *= 2;

	if(EventInstigator != None && Controller != None && Controller.SameTeamAs(EventInstigator.Controller) && TeamGame(Level.Game) != None)
		Damage *= TeamGame(Level.Game).FriendlyFireScale;

	//Let upgrades handle damage.
	if(Upgrade != None)
		Upgrade.NotifyTakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType);

	Health -= Damage;

	if(Health <= 0)
	{
		if(EventInstigator != None)
			Died(EventInstigator.Controller, DamageType, HitLocation);
		else
			Died(None, DamageType, HitLocation);
	}

	else
	{
		PlayHit(Damage, EventInstigator, HitLocation, DamageType, Momentum);

		if(Controller != None)
			Controller.NotifyTakeHit(EventInstigator, HitLocation, Damage, DamageType, Momentum);
	}
}

function Died(Controller Killer, class<DamageType> DamageType, vector HitLocation)
{
	//Before Upgrade.Died(): the self destruct inherits the instigator.
	RenewInstigator();

	if(Upgrade != None)
		Upgrade.Died();

	if(Killer != None)
	{
		HurtRadius(Default.Health * 0.125, (CollisionRadius + CollisionHeight) * 3, class'baDamTypeSentinelExplosion', 10000, Location);
	}

	if(Controller != None)
	{
		Controller.PawnDied(self);
		PlayDying(DamageType, HitLocation);
	}
	else
		Destroy();
}

//Damage telefraggers.
event EncroachedBy(Actor Other)
{
	if(Pawn(Other) != None && Vehicle(Other) == None)
	{
		gibbedBy(Other);
		Other.TakeDamage(Default.Health * 0.125, Instigator, Location, normal(Other.Location - Location) * 10000, class'baDamTypeSentinelExplosion');
	}
}

simulated function PlayDying(class<DamageType> DamageType, vector HitLoc)
{
	if(bDied)
		return;

	bTearOff = true;
	LifeSpan = 0.1;

	if(Level.NetMode != NM_DedicatedServer)
	{
		PlaySound(sound'WeaponSounds.BExplosion3',, 2.5*TransientSoundVolume);
		Spawn(class'RocketExplosion',,, Location, rotator(vect(0, 0, -1)));
		Spawn(class'ExplosionCrap',,, Location, rotator(vect(0, 0, -1)));
		Spawn(class'RocketMark', self,, Location + vect(0, 0, -46), rotator(vect(0, 0, -1)));
		SpawnGibs();
	}

	bDied = true;
}

function JumpOffPawn()
{
	Velocity += (100 + CollisionRadius) * VRand();
	Velocity.Z = 200 + CollisionHeight;
	SetPhysics(PHYS_Falling);
	bNoJumpAdjust = true;
}

event BaseChange()
{
	//Never ride on vehicles. Karma vehicles are already ignored via bIgnoreVehicles; this catches non-Karma ones (stationary turrets).
	if(Vehicle(Base) != None)
	{
		JumpOffPawn();
		return;
	}

	if(Controller == None || bWasBased)
		Destroy();

	Super.BaseChange();

	if(Base != None)
	{
		SetCollision(true, true, true);
		bCollideWorld = false; //Prevents movers/encroachers from pushing based Sentinels.
		SetPhysics(PHYS_None);
		Skins[0] = Default.Skins[0];
		RepSkin = Skins[0];

		bWasBased = true;

		if(bActorShadows && class'xPawn'.Default.bPlayerShadows && Level.NetMode != NM_DedicatedServer)
		{
			PlayerShadow = Spawn(class'ShadowProjector',Self,'',Location);
			PlayerShadow.ShadowActor = self;
			PlayerShadow.bBlobShadow = class'xPawn'.Default.bBlobShadow;
			PlayerShadow.LightDirection = Normal(ShadowDir);
			PlayerShadow.LightDistance = 320;
			PlayerShadow.MaxTraceDistance = 350;
			PlayerShadow.InitShadow();
		}

		//Fix for Sentinel getting based before it is initialized.
		if(baSentinelController(Controller).Cannon == None)

		baSentinelController(Controller).Cannon = self;

		Controller.GotoState('Waiting');
	}
	else
		bCollideWorld = true;
}

event PhysicsVolumeChange(PhysicsVolume NewVolume)
{
	if(NewVolume.bWaterVolume)
		Died(None, None, Location);
}

//So Sentinels can't pick up the flag (D'oh!).
simulated function bool IsPlayerPawn()
{
	return false;
}

//Can't place two Sentinels on top of each other.
event bool EncroachingOn(actor Other)
{
	if(Other.IsA('baSentinel'))
		Destroy();

	return false;
}

//Will be destroyed if placed under a mover.
function PlayMoverHitSound()
{
	TakeDamage(250, None, Location, vect(0, 0, 0), class'Crushed');
}

simulated singular function Touch(Actor Other)
{
	if(Other == None)
		return;

	//Force grenades and baBioGlobs to explode when they hit a Sentinel.
	if(Other.IsA('Grenade'))
		Projectile(Other).Explode(Other.Location, Normal(Other.Velocity));
	else if(Other.IsA('BioGlob'))
		Projectile(Other).BlowUp(Other.Location);
	else if(Other.IsA('TransBeacon') && VSize(Other.Velocity) < 500) //Make telefragging more difficult.
		Other.Velocity *= 3.0;
}

simulated function Tick(float dt)
{
	if(bDied)
		return;

	if(bTearOff)
	{
		PlayDying(None, Location);
		return;
	}

	//Make very sure that team marker has been spawned.
	SetTeamMarker();

	CurrentAim = Normalize(CurrentAim);

	//Work out how best to rotate towards the target.
	//Slowly pan around until a target is aquired.
	if(Target == None)
	{
		DesiredPitch = 0;
		DesiredYaw = CurrentAim.Roll + 300;
	}

	//Add a bit of damping, to reduce jitter.
	if(Abs(DesiredPitch - CurrentAim.Yaw) < 2048)
		CurrentPitchSpeed = PitchSpeed * Abs(DesiredPitch - CurrentAim.Yaw) / 2048;
	else
		CurrentPitchSpeed = PitchSpeed;

	if(Abs(DesiredYaw  - CurrentAim.Roll) < 2048)
		CurrentYawSpeed = YawSpeed * Abs(DesiredYaw  - CurrentAim.Roll) / 2048;
	else
		CurrentYawSpeed = YawSpeed;

	//Rotate towards the target as fast as possible.
	if(DesiredYaw ClockWiseFrom CurrentAim.Roll)
	{
		DesiredYaw = CurrentAim.Roll + dt * CurrentYawSpeed;

		if(!(DesiredYaw ClockWiseFrom CurrentAim.Roll))
			DesiredYaw = CurrentAim.Roll;
	}
	else
	{
		DesiredYaw = CurrentAim.Roll - dt * CurrentYawSpeed;

		if(DesiredYaw ClockWiseFrom CurrentAim.Roll)
			DesiredYaw = CurrentAim.Roll;
	}

	if(DesiredPitch ClockWiseFrom CurrentAim.Yaw)
	{
		DesiredPitch = CurrentAim.Yaw + dt * CurrentPitchSpeed;

		if(!(DesiredPitch ClockWiseFrom CurrentAim.Yaw))
			DesiredPitch = CurrentAim.Yaw;
	}
	else
	{
		DesiredPitch = CurrentAim.Yaw  - dt * CurrentPitchSpeed;

		if(DesiredPitch ClockWiseFrom CurrentAim.Yaw)
			DesiredPitch = CurrentAim.Yaw;
	}

	DesiredYaw = DesiredYaw % 65536;
	DesiredPitch = DesiredPitch % 65536;

	//Limit rotation.
	if(DesiredPitch > MaxPitch)
	{
		DesiredPitch = MaxPitch;
		PitchSpeed = 0;
	}
	else if(DesiredPitch < MinPitch)
	{
		DesiredPitch = MinPitch;
		PitchSpeed = 0;
	}
	else
		PitchSpeed = Default.PitchSpeed;

	CurrentAim.Roll = int(DesiredYaw);
	CurrentAim.Yaw = int(DesiredPitch);
	CurrentAim.Pitch = 0;

	RotateCannon();
}

simulated function RotateCannon()
{
	local Rotator r;

	//Ugly stuff this: rotate Sentinel to face aiming direction, then rotate base backwards the same amount to make it appear to stay still.
	r.Yaw = CurrentAim.Roll;
	SetRotation(r);
	r.Yaw = -CurrentAim.Roll;
	SetBoneRotation('bone_base', r, 0, 1);

	SetBoneRotation('Bone_pivot01', CurrentAim, 0, 1);
}

simulated event Destroyed()
{
	local int i;

	if(TeamMarker != None)
		TeamMarker.Destroy();

	if(PlayerShadow != None)
		PlayerShadow.Destroy();

	for(i = 0; i < Attached.length; i++)
	{
		if(Attached[i].IsA('xEmitter') && !Attached[i].IsA('BloodJet'))
			xEmitter(Attached[i]).mREGEN = false;
	}

	if(Upgrade != None)
		Upgrade.RemoveUpgrade(true);

	Super.Destroyed();
}

function PlayHit(float Damage, Pawn InstigatedBy, vector HitLocation, class<DamageType> damageType, vector Momentum)
{
	local Actor a;
	local class<Actor> EmitterClass;
	local int i, EffectCount;

	if(Damage < 1)
		return;

	if(Upgrade != None)
		Upgrade.PlayHit();

	SetOverlayMaterial(DamageOverlay, DamageOverlayTime, false);

	PlaySound(DamageSounds[Rand(4)],, 1.5*TransientSoundVolume);

	EmitterClass = GibGroupClass.static.GetBloodEmitClass();

	for(i = 0; i < Attached.Length; i++)
	{
		if(Attached[i] == None)
			continue;

		if(ClassIsChildOf(EmitterClass, Attached[i].Class))
			EffectCount++;
	}

	if(EffectCount > 3)
		return;

	a = Spawn(EmitterClass,,, HitLocation, rotator(-Momentum));
	a.SetBase(self);
}

simulated function SpawnGibs()
{
        SpawnGiblet(GibGroupClass.static.GetGibClass(EGT_Calf));
        SpawnGiblet(GibGroupClass.static.GetGibClass(EGT_Forearm));
        SpawnGiblet(GibGroupClass.static.GetGibClass(EGT_Hand));
        SpawnGiblet(GibGroupClass.static.GetGibClass(EGT_Head));
	SpawnGiblet(GibGroupClass.static.GetGibClass(EGT_Torso));
        SpawnGiblet(GibGroupClass.static.GetGibClass(EGT_Upperarm));
}

simulated function SpawnGiblet(class<Gib> GibClass)
{
	local Gib Giblet;
	local rotator GibRotation;
	local vector GibLocation;

	Giblet = Spawn(GibClass);

	if(Giblet == None)
		return;

	GibLocation = Location;
	GibLocation.Y -= 56;
	GibLocation.Y += FRand() * 112;
	Giblet.SetLocation(GibLocation);

	GibRotation.Pitch = FRand() * 65536;
	GibRotation.Yaw = FRand() * 65536;
	GibRotation.Roll = FRand() * 65536;

	Giblet.Velocity = vector(GibRotation) * FRand() * 512.0;
}

function NewTarget(Pawn NewEnemy)
{
	Target = NewEnemy;

	//Tell inventory of new target.
	if(Upgrade != None)
		Upgrade.NewTarget(NewEnemy);
}

function SetWaiting()
{
	Target = None;

	//Tell inventory that sentinel is idle.
	if(Upgrade != None)
		Upgrade.SetWaiting();
}

function bool FireAt(vector Spot)
{
	local rotator Aim;
	local vector Origin;
	local vector HeadSpot;

	Origin = Location;
	Origin.Z += BaseEyeHeight;

	//Target too far away.
	if(VSize(Target.Location - Origin) > FMin(SightRadius, SWeapon.MaxRange()))
		return false;

	//Target not in field of fire.
	if(Abs(DesiredPitch - CurrentAim.Yaw) > MaxAimError || Abs(DesiredYaw  - CurrentAim.Roll) > MaxAimError)
		return false;

	Aim.Yaw = CurrentAim.Roll;
	Aim.Pitch = CurrentAim.Yaw;

	if(!Controller.LineOfSightTo(Target))
		return false;

	//Possibly try for a headshot, if the middle is not in line-of-sight and the cannon is going for a direct shot.
	//TODO: Maybe allow for non-zero sized projectiles.
	//TODO: Maybe try other spots too (sides, feet).
	if(VSize(Spot - Target.Location) < 100 && !FastTrace(Spot, Origin))
	{
		HeadSpot = Spot;
		HeadSpot.Z += 0.9 * Target.CollisionHeight;

		if(FastTrace(HeadSpot, Origin))
			Spot = HeadSpot;
		else
			return false;
	}

	RenewInstigator();

	if(SWeapon != None)
		SWeapon.FireAt(Origin, vector(Aim), normal(Spot - Origin));

	if(Upgrade != None)
		Upgrade.Fired();

	return true;
}

function int AmmoValue()
{
	return (0.5 * AmmoCost * Health / Default.Health);
}

//=============================================================================
// Upgrade functions:
//=============================================================================

function bool CreateUpgrade(class<baSentinelUpgrade> NewUpgradeClass)
{
	local baSentinelUpgrade NewUpgrade;

	if(!AllowUpgrade(NewUpgradeClass))
		return false;

	NewUpgrade = spawn(NewUpgradeClass, self);

	if(NewUpgrade != None)
	{
		if(Upgrade != None)
			Upgrade.AddUpgrade(NewUpgrade);
		else
			Upgrade = NewUpgrade;

		NewUpgrade.SetBase(self);
		NewUpgrade.InitFor(self);

		if(NewUpgrade.IsA('baSentinelWeapon'))
		{
			if(SWeapon != None)
				SWeapon.RemoveUpgrade();

			SWeapon = baSentinelWeapon(NewUpgrade);

			Upgrade.ChangedWeapon();
			Controller.ChangedWeapon();
		}

		//log("Created upgrade:"@NewUpgrade);

		return true;
	}

	return false;
}

//Prevent upgrades here.
simulated function bool AllowUpgrade(class<baSentinelUpgrade> NewUpgradeClass)
{
	if(NewUpgradeClass == None)
		return false;

	//Do not allow two of the same upgrade.
	if(HasUpgrade(NewUpgradeClass))
		return false;

	if(NewUpgradeClass.Default.bInvasionOnly && !bIsInvasion)
		return false;


	return true;
}

//Returns true if this upgrade has already been applied.
simulated function bool HasUpgrade(class<baSentinelUpgrade> NewUpgradeClass)
{
	local baSentinelUpgrade U;

	if(Upgrade == None)
		return false;

	for(U = Upgrade; U != None; U = U.NextUpgrade)
	{
		if(U.Class == NewUpgradeClass)
			return true;

		//Just in case the list turns into a loop.
		if(U.NextUpgrade != None && U.NextUpgrade == Upgrade)
			U.NextUpgrade = None;
	}

	return false;
}

//=============================================================================
// Debugging:
//=============================================================================

simulated function DisplayDebug(Canvas Canvas, out float YL, out float YPos)
{
	local baSentinelUpgrade U;

	Super.DisplayDebug(Canvas, YL, YPos);

	Canvas.SetDrawColor(255,255,255);

	Canvas.DrawText("CurrentYawSpeed:"@CurrentYawSpeed@"CurrentPitchSpeed:"@CurrentPitchSpeed);
	YPos += YL;
	Canvas.SetPos(4,YPos);

	Canvas.DrawText("DesiredYaw:"@DesiredYaw@"DesiredPitch:"@DesiredPitch);
	YPos += YL;
	Canvas.SetPos(4,YPos);

	Canvas.DrawText("CurrentYaw:"@normalize(CurrentAim).Roll@"CurrentPitch:"@normalize(CurrentAim).Yaw);
	YPos += YL;
	Canvas.SetPos(4,YPos);

	if(Upgrade == None)
		return;

	for(U = Upgrade; U != None; U = U.NextUpgrade)
	{
		Canvas.DrawText("Upgrade:"@U);
		YPos += YL;
		Canvas.SetPos(4,YPos);
	}
}

defaultproperties
{
     YawSpeed=30000.000000
     PitchSpeed=30000.000000
     maxPitch=8192.000000
     MinPitch=-8192.000000
     AimAhead=1.000000
     MaxAimError=4096.000000
     SensorAngle=90.000000
     AmmoCost=100
     GibGroupClass=Class'XEffects.xBotGibGroup'
     DamageOverlay=Shader'XGameShaders.PlayerShaders.LightningHit'
     DamageOverlayTime=1.000000
     DamageSounds(0)=Sound'WeaponSounds.BaseImpactAndExplosions.BBulletImpact11'
     DamageSounds(1)=Sound'WeaponSounds.BaseImpactAndExplosions.BBulletImpact12'
     DamageSounds(2)=Sound'WeaponSounds.BaseImpactAndExplosions.BBulletImpact13'
     DamageSounds(3)=Sound'WeaponSounds.BaseImpactAndExplosions.BShieldReflection'
     ShadowDir=(X=1.000000,Y=1.000000,Z=3.000000)
     AquiredSound=Sound'GeneralAmbience.beep7'
     ActivateSound=Sound'GeneralAmbience.beep2'
     bCanJump=False
     bCanWalk=False
     bCanDoubleJump=False
     SightRadius=10000.000000
     MaxFallSpeed=400.000000
     BaseEyeHeight=0.000000
     EyeHeight=0.000000
     Health=1000
     ControllerClass=Class'SENTINELSTEROIDS.baSentinelController'
     bActorShadows=True
     bStasis=False
     Mesh=SkeletalMesh'Cannons.FloorCannon'
     Skins(0)=Texture'XGameTextures.FloorCannonTex'
     Skins(1)=Texture'EXTREMES.Cannons.FloorCannonTex'
     AmbientGlow=64
     bCollideWhenPlacing=True
     bDestroyInPainVolume=True
     bCanTeleport=False
     CollisionRadius=48.000000
     CollisionHeight=32.000000
     bUseCylinderCollision=True
     bBlockKarma=True
     bIgnoreVehicles=True
     bRotateToDesired=False
     Mass=1000.000000
     RotationRate=(Pitch=0,Yaw=0,Roll=0)
}
