/**
Badgers_V2.DamTypeFlameBadgerFlamethrower

Creation date: 2014-01-26 13:30
Last change: $Id$
Copyright (c) 2014, Wormbo
*/

class DamTypeFlameBadgerFlamethrower extends VehicleDamageType;


static function GetHitEffects(out class<xEmitter> HitEffects[4], int VictimHealth)
{
	HitEffects[0] = class'HitSmoke';

	if (VictimHealth <= 0)
		HitEffects[1] = class'HitFlameBig';
	else if (FRand() < 0.8)
		HitEffects[1] = class'HitFlame';
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     VehicleClass=Class'CSBadgerFix.FlameBadger'
     DeathString="%o was roasted by %k's Flame Badger."
     FemaleSuicide="%o roasted herself."
     MaleSuicide="%o roasted himself."
     bDetonatesGoop=True
     bDelayedDamage=True
     bFlaming=True
     FlashFog=(X=700.000000,Y=100.000000)
     VehicleDamageScaling=0.500000
     VehicleMomentumScaling=0.500000
}
