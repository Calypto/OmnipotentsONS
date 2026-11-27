//=============================================================================
// bbaSentinelShield - Protects baSentinel from 100% of damage.
// http://come.to/MrEvil
//=============================================================================
class baSentinelShield extends baSentinelUpgrade;

var() int ShieldAmount;
var() sound AbsorbSound, DrainedSound;

var baoShieldSphere baShieldSphere;
var float LastHitTime;

struct HitDataStruct
{
	var vector HitLocation;
	var vector HitNormal;
};

var HitDataStruct HitData;
var byte HitCount, LastHitCount;

replication
{
	unreliable if(Role == ROLE_Authority)
		HitCount, HitData;
}

function InitFor(baSentinel S)
{
	Super.InitFor(S);

	baShieldSphere = spawn(class'SENTINELSTEROIDS.baoShieldSphere', S);

	if(baShieldSphere == None)
		warn("Failed to spawn collision sphere for"@self);

	baShieldSphere.Shield = self;
	baShieldSphere.SetLocation(S.Location + S.CentreOffset);
	baShieldSphere.SetBase(S);
}

//baSentinel can't be damaged whilstbaShield is up (some damage does get throughbaShield and so must be stopped here).
function NotifyTakeDamage(out int Damage, Pawn EventInstigator, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	ShieldAmount -= Damage;

	if(ShieldAmount > 0)
	{
		Damage = 0;

		if(Level.TimeSeconds - LastHitTime > 0.1)
		{
			HitCount++;
			HitData.HitLocation = baShieldSphere.Location + normal(HitLocation - Location) * 64 * baShieldSphere.DrawScale;
			HitData.HitNormal = HitLocation - baShieldSphere.Location;

			if(Level.NetMode != NM_DedicatedServer)
				HitEffects();

			LastHitTime = Level.TimeSeconds;
		}

		Super.NotifyTakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType);
	}
	else
	{
		Damage = Abs(ShieldAmount);
		PlaySound(DrainedSound);

		Super.NotifyTakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType);

		RemoveUpgrade();
	}
}

simulated function HitEffects()
{
	PlaySound(AbsorbSound);
	spawn(class'SENTINELSTEROIDS.baShieldHitEffect',,, HitData.HitLocation, rotator(HitData.HitNormal));
}

simulated event PostNetReceive()
{
	if(HitCount != LastHitCount)
	{
		HitEffects();
		LastHitCount = HitCount;
	}
}

function ShieldAbsorb(int Damage, Pawn EventInstigator, vector HitLocation, vector Momentum, class<DamageType> DamageType)
{
	baSentinel.TakeDamage(Damage, EventInstigator, HitLocation, Momentum, DamageType);
}

function Destroyed()
{
	if(baShieldSphere != None)
		baShieldSphere.Destroy();
}

defaultproperties
{
     ShieldAmount=1000
     AbsorbSound=ProceduralSound'WeaponSounds.ShieldGun.ShieldReflection'
     DrainedSound=SoundGroup'WeaponSounds.RocketLauncher.SeekLost'
     AmmoCost=80
     UpgradeName="Molecular baShield"
     Description="A molecularbaShield to provide complete protection from any and all weapons a baSentinel is likely to be faced with whilst allowing the baSentinel to continue firing unaffected. The standard battery fitted provides enough power to absorb substantial punishment before running out.||ThebaShield will detect the presence of a deployer held by an ally and will deactivate locally, allowing repairs and upgrades to be carried out without disrupting the integrity of thebaShield as a whole."
     ActivateSound=SoundGroup'WeaponSounds.ShieldGun.ShieldNoise'
     bNetNotify=True
}
