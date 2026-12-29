// ============================================================================
// Link Goliath cannon: the stock Goliath cannon firing link shells. When the tank
// is linked, the linked plasma sound plays along with the shot.
//
// The stock projectile code ignores FireSoundPitch, so FireSoundClass is None and
// the shot is played from here instead, as CannonFireSound at FireSoundPitch.
// ============================================================================
class LinkGoliathCannon extends ONSHoverTankCannon;

var() Sound CannonFireSound;		// pitch is FireSoundPitch: 1.0 is normal, lower is deeper, the engine limits it to 0.5 - 2.0
var() Sound LinkedFireSound;
var() float LinkedFireVolumes[4];	// LinkedFireSound volume at 0, 1, 2 and 3+ linkers, 1.0 is as loud as the link tanks, 2.0 is the loudest

simulated function float GetLinkedFireVolume()
{
	if (LinkTank3(Instigator) == None)
		return 0;
	return LinkedFireVolumes[Clamp(LinkTank3(Instigator).Links, 0, 3)];
}

// Server: everyone but the shooter hears it from here
function Projectile SpawnProjectile(class<Projectile> ProjClass, bool bAltFire)
{
	local Projectile P;
	local float Volume;

	P = Super.SpawnProjectile(ProjClass, bAltFire);
	if (P != None)
	{
		PlayOwnedSound(CannonFireSound, SLOT_None, FireSoundVolume/255.0,, FireSoundRadius, FireSoundPitch, false);

		Volume = GetLinkedFireVolume();
		if (Volume > 0)
			PlayOwnedSound(LinkedFireSound, SLOT_None, Volume,, FireSoundRadius,, false);
	}
	return P;
}

// Shooter's client: played right away, like the stock fire sound
simulated event OwnerEffects()
{
	local float Volume;

	Super.OwnerEffects();

	if (Role < ROLE_Authority)
	{
		PlaySound(CannonFireSound, SLOT_None, FireSoundVolume/255.0,, FireSoundRadius, FireSoundPitch, false);

		Volume = GetLinkedFireVolume();
		if (Volume > 0)
			PlaySound(LinkedFireSound, SLOT_None, Volume,, FireSoundRadius,, false);
	}
}

static function StaticPrecache(LevelInfo L)
{
	Super.StaticPrecache(L);

	L.AddPrecacheMaterial(Texture'AW-2004Particles.Weapons.PlasmaFlare');
	L.AddPrecacheMaterial(Texture'AW-2004Particles.Weapons.PlasmaStar');
}

simulated function UpdatePrecacheMaterials()
{
	Level.AddPrecacheMaterial(Texture'AW-2004Particles.Weapons.PlasmaFlare');
	Level.AddPrecacheMaterial(Texture'AW-2004Particles.Weapons.PlasmaStar');

	Super.UpdatePrecacheMaterials();
}

// ============================================================================

defaultproperties
{
     ProjectileClass=Class'LinkVehiclesOmni.LinkGoliathShell'
     Spread=0.000000
     FireSoundClass=None
     CannonFireSound=Sound'ONSVehicleSounds-S.TankFire01'
     FireSoundPitch=0.950000
     LinkedFireSound=Sound'WeaponSounds.LinkGun.BLinkedFire'
     LinkedFireVolumes(1)=0.600000
     LinkedFireVolumes(2)=0.800000
     LinkedFireVolumes(3)=1.000000
     EffectEmitterClass=Class'LinkVehiclesOmni.LinkGoliathMuzzleFlash'

     // No team skins: the tank puts its own accent skin on the cannon, and
     // SetTeam would replicate the plain one over it
     RedSkin=None
     BlueSkin=None
     Skins(0)=Shader'VMVehicles-TX.HoverTankGroup.HoverTankChassisFinalRED'
}
