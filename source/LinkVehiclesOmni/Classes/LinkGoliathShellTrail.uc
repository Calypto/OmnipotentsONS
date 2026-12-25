// ============================================================================
// Link Goliath shell trail: link colored, thicker with more linkers.
// ============================================================================
class LinkGoliathShellTrail extends ONSTankFireTrailEffect;

simulated function SetLinks(int NumLinks)
{
	local color C;

	NumLinks = Min(NumLinks, 3);
	C = class'LinkGoliathOmni'.default.LinkColors[NumLinks];

	Emitters[0].ColorScale[0].Color = C;
	Emitters[0].ColorScale[1].Color = C;
	Emitters[0].StartSizeRange.X.Min = 25 + 5 * NumLinks;
	Emitters[0].StartSizeRange.X.Max = Emitters[0].StartSizeRange.X.Min;

	// The star on the shell gets its color from the multiplier
	Emitters[1].ColorMultiplierRange.X.Min = C.R / 255.0;
	Emitters[1].ColorMultiplierRange.X.Max = Emitters[1].ColorMultiplierRange.X.Min;
	Emitters[1].ColorMultiplierRange.Y.Min = C.G / 255.0;
	Emitters[1].ColorMultiplierRange.Y.Max = Emitters[1].ColorMultiplierRange.Y.Min;
	Emitters[1].ColorMultiplierRange.Z.Min = C.B / 255.0;
	Emitters[1].ColorMultiplierRange.Z.Max = Emitters[1].ColorMultiplierRange.Z.Min;
	Emitters[1].StartSizeRange.X.Min = 20 + 4 * NumLinks;
	Emitters[1].StartSizeRange.X.Max = Emitters[1].StartSizeRange.X.Min;
}

defaultproperties
{
}
