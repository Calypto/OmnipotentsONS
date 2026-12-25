// ============================================================================
// Link Goliath muzzle flash: the stock one with the fire in the link color.
// ============================================================================
class LinkGoliathMuzzleFlash extends ONSTankFireEffect;

simulated function PostBeginPlay()
{
	local int i;
	local color C;

	Super.PostBeginPlay();

	// Spawned by the cannon, which sits on the tank
	if (Owner != None && LinkTank3(Owner.Base) != None)
		i = Min(LinkTank3(Owner.Base).Links, 3);
	C = class'LinkGoliathOmni'.default.LinkColors[i];

	// Fire ball: the stock texture is orange, which can't be tinted green
	Emitters[0].Texture = Texture'AW-2004Particles.Weapons.PlasmaFlare';
	Emitters[0].TextureUSubdivisions = 1;
	Emitters[0].TextureVSubdivisions = 1;
	Emitters[0].BlendBetweenSubdivisions = false;
	Emitters[0].UseRandomSubdivision = false;
	Emitters[0].ColorScale[0].Color = C;

	// Flash mesh
	Emitters[1].ColorScale[0].Color = C;

	// Barrel flames
	for (i = 4; i < 8; i++)
	{
		Emitters[i].Texture = Texture'AW-2004Particles.Weapons.PlasmaFlare';
		Emitters[i].ColorScale[0].Color = C;
	}
}

defaultproperties
{
}
