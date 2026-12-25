// ============================================================================
// Link Goliath cannon: the stock Goliath cannon firing link shells.
// ============================================================================
class LinkGoliathCannon extends ONSHoverTankCannon;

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
     EffectEmitterClass=Class'LinkVehiclesOmni.LinkGoliathMuzzleFlash'

     // No team skins: the tank puts its own accent skin on the cannon, and
     // SetTeam would replicate the plain one over it
     RedSkin=None
     BlueSkin=None
     Skins(0)=Shader'VMVehicles-TX.HoverTankGroup.HoverTankChassisFinalRED'
}
