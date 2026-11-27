//=============================================================================
// OmegaAimLaser
// Charge-up aim laser for Omega_Gun (red team / default colour).
// FX_IonPlasmaTank_AimLaser only follows an ONSHoverTank_IonPlasma_Weapon
// owner, so with Omega_Gun its beam never got a start/end point.
//=============================================================================
class OmegaAimLaser extends FX_Turret_IonCannon_LaserBeam;

var Omega_Gun GunOwner;

replication
{
	// Owning client traces the beam itself; others get Start/EndLocation.
	unreliable if (Role == ROLE_Authority && bNetInitial && bNetOwner)
		GunOwner;
}

function SetWeaponOwner()
{
	GunOwner = Omega_Gun(Owner);
}

simulated function UpdateBeamLocation()
{
	if (GunOwner != None)
		GunOwner.UpdateLaserBeamLocation(StartLocation, EndLocation);
}

defaultproperties
{
}
