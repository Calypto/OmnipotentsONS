// ============================================================================
// Link Tank gunner projectile.
// ============================================================================
class LinkTank3ProjectileSmall extends PROJ_LinkTurret_Plasma;

var() float LinkSizeScale; // fraction of LinkFire.LinkScale the plasma grows by when linked (stock = 1.0)

// ============================================================================
// Same as PROJ_LinkTurret_Plasma, but the plasma grows less per link to cut visual clutter.
// ============================================================================
simulated function LinkAdjust()
{
	if (Links > 0)
	{
		if (Plasma != None)
		{
			Plasma.SetSize(1.0 + LinkSizeScale * class'LinkFire'.default.LinkScale[Min(Links, 5)]);
			Plasma.SetYellowColor();
		}
		MaxSpeed = default.MaxSpeed + 350*Links;
		LightHue = 40;
	}
}

defaultproperties
{
     LinkSizeScale=0.400000
     Speed=2500.000000
     MaxSpeed=5000.000000
     Damage=30.000000
     DamageRadius=225.000000
     MyDamageType=Class'LinkVehiclesOmni.DamTypeLink3SecondaryPlasma'
     LifeSpan=4.000000
     VehicleDamageMult=1.60000
}
