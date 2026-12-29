class BadgerTurret extends ONSWeapon;


var vector OldDir;
var rotator OldRot;
var bool bSweepIdle; // Tick is off because nobody is standing on the vehicle

#exec OBJ LOAD FILE=..\Animations\ONSWeapons-A.ukx

static function StaticPrecache(LevelInfo L)
{
    L.AddPrecacheMaterial(Material'WeaponSkins.RocketShellTex');
    L.AddPrecacheMaterial(Material'XEffects.RocketFlare');
    L.AddPrecacheMaterial(Material'XEffects.SmokeAlphab_t');
    L.AddPrecacheMaterial(Material'AW-2004Particles.Weapons.TankTrail');
    L.AddPrecacheMaterial(Material'AW-2004Particles.Weapons.SmokePanels2');
    L.AddPrecacheMaterial(Material'ONSInterface-TX.tankBarrelAligned');
    L.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.cloudParticleOrange');
    L.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.TankDustKick1');
    L.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.TankDustKick');
    L.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.tankHitRocks');
    L.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.DirtPuffTEX');
}

simulated function UpdatePrecacheMaterials()
{
    Level.AddPrecacheMaterial(Material'WeaponSkins.RocketShellTex');
    Level.AddPrecacheMaterial(Material'XEffects.RocketFlare');
    Level.AddPrecacheMaterial(Material'XEffects.SmokeAlphab_t');
    Level.AddPrecacheMaterial(Material'AW-2004Particles.Weapons.TankTrail');
    Level.AddPrecacheMaterial(Material'AW-2004Particles.Weapons.SmokePanels2');
    Level.AddPrecacheMaterial(Material'ONSInterface-TX.tankBarrelAligned');
    Level.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.cloudParticleOrange');
    Level.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.TankDustKick1');
    Level.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.TankDustKick');
    Level.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.tankHitRocks');
    Level.AddPrecacheMaterial(Material'VMParticleTextures.TankFiringP.DirtPuffTEX');

    Super.UpdatePrecacheMaterials();
}

simulated function UpdatePrecacheStaticMeshes()
{
	Level.AddPrecacheStaticMesh(StaticMesh'WeaponStaticMesh.RocketProj');
	Super.UpdatePrecacheStaticMeshes();
}

function byte BestMode()
{
	return 0;
}

simulated function PostBeginPlay()
{
	Super.PostBeginPlay();

	OldDir = Vector(CurrentAim);
}

// Called by the vehicle's Attach() when a pawn lands on it.
function RiderAttached()
{
	local coords WeaponBoneCoords;

	if ( !bSweepIdle )
		return;

	bSweepIdle = false;
	WeaponBoneCoords = GetBoneCoords(YawBone);
	OldDir = WeaponBoneCoords.XAxis;
	Enable('Tick');
}

// Knocks pawns standing on the vehicle off when the barrel sweeps into them.
// Only runs while there is somebody to knock off: it turns itself off, and RiderAttached() turns it back on.
function Tick(float Delta)
{
	local int i;
	local bool bHasRiders, bCanSweep;
	local Vehicle V;
	local xPawn P;
	local vector NewDir, PawnDir;
	local coords WeaponBoneCoords;

	V = Vehicle(Base);
	if ( V == None )
		return;

	WeaponBoneCoords = GetBoneCoords(YawBone);
	NewDir = WeaponBoneCoords.XAxis;
	bCanSweep = (V.Controller != None) && (NewDir.Z < 0.9);

	for ( i=0; i<V.Attached.Length; i++ )
	{
		P = xPawn(V.Attached[i]);
		if ( (P != None) && (P != V.Driver) )
		{
			bHasRiders = true;
			if ( bCanSweep && (P.Physics != PHYS_None) )
			{
				PawnDir = P.Location - WeaponBoneCoords.Origin;
				PawnDir.Z = 0;
				PawnDir = Normal(PawnDir);
				if ( ((PawnDir.X <= NewDir.X) && (PawnDir.X > OldDir.X))
					|| ((PawnDir.X >= NewDir.X) && (PawnDir.X < OldDir.X)) )
				{
					if ( ((PawnDir.Y <= NewDir.Y) && (PawnDir.Y > OldDir.Y))
						|| ((PawnDir.Y >= NewDir.Y) && (PawnDir.X < OldDir.Y)) )
					{
						P.SetPhysics(PHYS_Falling);
						P.Velocity = WeaponBoneCoords.YAxis;
						if ( ((NewDir - OldDir) Dot WeaponBoneCoords.YAxis) < 0 )
							P.Velocity *= -1;
						P.Velocity = 500 * (P.Velocity + 0.3*NewDir);
						P.Velocity.Z = 200;
					}
				}
			}
		}
	}
	OldDir = NewDir;

	// Only these vehicles call RiderAttached(). On any other vehicle, Tick has to stay on.
	if ( !bHasRiders && ((Badger(V) != None) || (HoverBadgerOmni(V) != None)) )
	{
		bSweepIdle = true;
		Disable('Tick');
	}
}

defaultproperties
{
     YawBone="BadgerTurret"
     PitchBone="TurretBarrel"
     PitchUpLimit=6000
     PitchDownLimit=61500
     WeaponFireAttachmentBone="TurretFire"
     WeaponFireOffset=200.000000
     RotationsPerSecond=0.900000
     Spread=0.005000
     RedSkin=Texture'Badger_Tex.Badger.BadgerRed'
     BlueSkin=Texture'Badger_Tex.Badger.BadgerBlue'
     FireInterval=2.000000
     EffectEmitterClass=Class'CSBadgerFix.ONSBadgerFireEffect'
     FireSoundClass=Sound'Badger_Sound.BadgerCannon'
     FireSoundVolume=535.000000
     FireForce="Explosion05"
     ProjectileClass=Class'CSBadgerFix.BadgerProjectile'
     ShakeRotMag=(Z=250.000000)
     ShakeRotRate=(Z=2500.000000)
     ShakeRotTime=6.000000
     ShakeOffsetMag=(Z=10.000000)
     ShakeOffsetRate=(Z=200.000000)
     ShakeOffsetTime=10.000000
     AIInfo(0)=(bTrySplash=True,bLeadTarget=True,WarnTargetPct=0.750000,RefireRate=0.500000)
     Mesh=SkeletalMesh'CSBadgerFix.BadgerTurret'
     bSelected=True
}
