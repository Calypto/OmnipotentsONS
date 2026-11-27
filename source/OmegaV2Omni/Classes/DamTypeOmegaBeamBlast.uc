//=============================================================================
// DamTypeOmegaBeamBlast
// Omega primary (ion beam) blast. bDelayedDamage lets Pawn/Vehicle/PowerCore
// TakeDamage and TeamGame.ReduceDamage fall back to the victim's
// DelayedDamageInstigatorController when the beam's Instigator (the Omega)
// no longer has a Controller (driver exited/died, Omega destroyed).
//=============================================================================
class DamTypeOmegaBeamBlast extends DamTypeIonTankBlast
	abstract;

defaultproperties
{
     VehicleClass=Class'OmegaV2Omni.OmegaV2Omni'
     bDelayedDamage=True
}
