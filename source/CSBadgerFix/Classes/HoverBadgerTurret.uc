//=============================================================================
// HoverBadgerTurret.
//=============================================================================
class HoverBadgerTurret extends BadgerTurret;

// Kickback, relative to the Hoverbadger's rotation. Speed change in UU/s = FireImpulse * 0.01 / VehicleMass.
// The default is what the old AddVelocity() kick (X=75000) came to on a 30Hz server.
var() vector FireImpulse;

// Hoverbadger cannon should "kick back" the Hoverbadger upon fire.
// Uses a Karma impulse, because it doesn't depend on the tick rate. AddVelocity() does: Karma ignores
// Velocity, so it only made ONSHoverCraft's damping force huge for the length of one physics step.
function Projectile SpawnProjectile(class<Projectile> ProjClass, bool bAltFire)
{
	local Projectile P;
	local vector Kick;

	P = Super.SpawnProjectile(ProjClass, bAltFire);
	if (P != None)
	{
		Vehicle(Owner).Throttle = 0;
		Kick = FireImpulse >> Owner.Rotation;
		Kick.Z = 0; // Horizontal only, like the damping force was
		Owner.KAddImpulse(Kick, vect(0,0,0)); // Zero position = center of mass, so no spin
	}

	return P;
}

defaultproperties
{
     FireImpulse=(X=-123750.000000)
     YawEndConstraint=0.000000
     RotationsPerSecond=2.000000
     RedSkin=Texture'Badger_Tex.Badger.BadgerRed'
     BlueSkin=Texture'Badger_Tex.Badger.BadgerBlue'
     FireInterval=1.250000
     FireSoundClass=Sound'Badger_Sound.BadgerCannon'
     ProjectileClass=Class'CSBadgerFix.HoverBadgerProjectile'
}
