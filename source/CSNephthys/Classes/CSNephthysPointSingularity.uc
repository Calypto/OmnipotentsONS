class CSNephthysPointSingularity extends NephthysPointSingularity;

/**
Same attraction as the stock singularity (no team filter), through the shared
octree-based loop in CSNephthysGravityVortex.
*/
simulated function Attract(float DeltaTime, float RadiusScale, float StrengthScale)
{
	class'CSNephthysGravityVortex'.static.AttractActors(self, DeltaTime, AttractionRadius * RadiusScale, AttractionStrength * StrengthScale, -1);
}

defaultproperties
{
}
