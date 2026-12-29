/**
Badgers_V2.FlameBadgerTurret

Creation date: 2014-01-26 13:11
Last change: $Id$
Copyright (c) 2014, Wormbo
*/

class FlameBadgerTurret extends BadgerTurret;


var() float FireRecoilAmount;


// The shot pushes the vehicle back.
function Projectile SpawnProjectile(class<Projectile> ProjClass, bool bAltFire)
{
	local Projectile Proj;

	Proj = Super.SpawnProjectile(ProjClass, bAltFire);
	if (Proj != None && FireRecoilAmount != 0.0)
	{
		if (ONSWeaponPawn(Owner) != None && ONSWeaponPawn(Owner).VehicleBase != None)
			ONSWeaponPawn(Owner).VehicleBase.KAddImpulse(-FireRecoilAmount * Proj.Velocity, Location);
		else
			Owner.KAddImpulse(-FireRecoilAmount * Proj.Velocity, Location);
	}
	return Proj;
}

// Alt fire only zooms: no firing effects when fire is released while the zoom button is held.
simulated function ClientStartFire(Controller C, bool bAltFire)
{
	if (!bAltFire)
		Super.ClientStartFire(C, bAltFire);
}



//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     FireRecoilAmount=3.500000
     WeaponFireOffset=0.000000
     EffectEmitterClass=Class'CSBadgerFix.BadgerFireEffect'
     FireSoundVolume=512.000000
     AIInfo(0)=(bTrySplash=True,bLeadTarget=True,WarnTargetPct=0.750000,RefireRate=0.800000)
     RedSkin=Shader'CSBadgerFix.FlameBadger.FlameBadgerRed'
     BlueSkin=Shader'CSBadgerFix.FlameBadger.FlameBadgerBlue'
     ProjectileClass=Class'CSBadgerFix.FlameBadgerProjectile'
}
