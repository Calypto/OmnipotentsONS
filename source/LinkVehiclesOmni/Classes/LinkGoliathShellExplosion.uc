// ============================================================================
// Link Goliath shell explosion: stock rocks and smoke, link colored fire and sparks.
// ============================================================================
class LinkGoliathShellExplosion extends ONSTankHitRockEffect;

simulated function SetLinks(int NumLinks)
{
	local color C;

	C = class'LinkGoliathOmni'.default.LinkColors[Min(NumLinks, 3)];

	// Fire ball: the stock texture is orange, which can't be tinted green
	Emitters[5].Texture = Texture'AW-2004Particles.Weapons.PlasmaFlare';
	Emitters[5].TextureUSubdivisions = 1;
	Emitters[5].TextureVSubdivisions = 1;
	Emitters[5].BlendBetweenSubdivisions = false;
	Emitters[5].ColorScale[0].Color = C;
	Emitters[5].ColorScale[1].Color = C;

	// Sparks
	Emitters[6].ColorScale[0].Color = C;
	Emitters[6].ColorScale[1].Color = C * 0.6;
}

defaultproperties
{
}
