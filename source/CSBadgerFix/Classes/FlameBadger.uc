/**
Badgers_V2.FlameBadger

Creation date: 2014-01-26 11:57
Last change: $Id$
Copyright (c) 2014, Wormbo
*/

class FlameBadger extends MyBadger;

#exec TEXTURE IMPORT NAME=BadgerNoColor FILE=Textures\BadgerNoColor.dds GROUP=Skins
#exec TEXTURE IMPORT NAME=FlameBadgerAddRed FILE=Textures\FlameBadgerAddRed.dds GROUP=Skins
#exec TEXTURE IMPORT NAME=FlameBadgerAddBlue FILE=Textures\FlameBadgerAddBlue.dds GROUP=Skins



//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     //FirstDestructionEffectClass=Class'CSBadgerFix.FlameBadgerExplosion'
     //InstantDisintegrationEffectClass=Class'CSBadgerFix.FlameBadgerExplosion'
     DriverWeapons(0)=(WeaponClass=Class'CSBadgerFix.FlameBadgerFlamethrower')
     PassengerWeapons(0)=(WeaponPawnClass=Class'CSBadgerFix.FlameBadgerTurretPawn')

     Begin Object Class=Combiner Name=FlameBadgerCombinerRed
         CombineOperation=CO_Add_With_Mask_Modulation
         Material1=Texture'CSBadgerFix.Skins.FlameBadgerAddRed'
         Material2=Texture'CSBadgerFix.Skins.BadgerNoColor'
     End Object
     Begin Object Class=Shader Name=FlameBadgerRed
         Diffuse=Combiner'CSBadgerFix.FlameBadger.FlameBadgerCombinerRed'
     End Object
     RedSkin=Shader'CSBadgerFix.FlameBadger.FlameBadgerRed'

     Begin Object Class=Combiner Name=FlameBadgerCombinerBlue
         CombineOperation=CO_Add_With_Mask_Modulation
         Material1=Texture'CSBadgerFix.Skins.FlameBadgerAddBlue'
         Material2=Texture'CSBadgerFix.Skins.BadgerNoColor'
     End Object
     Begin Object Class=Shader Name=FlameBadgerBlue
         Diffuse=Combiner'CSBadgerFix.FlameBadger.FlameBadgerCombinerBlue'
     End Object
     BlueSkin=Shader'CSBadgerFix.FlameBadger.FlameBadgerBlue'

     DisintegrationHealth=0.000000
     ExplosionDamage=300.000000
     ExplosionRadius=800.000000
     ExplosionMomentum=100000.000000
     ExplosionDamageType=Class'CSBadgerFix.DamTypeFlameBadgerExplosion'
     VehiclePositionString="in a Flame Badger"
     VehicleNameString="Flame Badger"
     RanOverDamageType=Class'CSBadgerFix.DamTypeFlameBadgerRoadkill'
     CrushedDamageType=Class'CSBadgerFix.DamTypeFlameBadgerPancake'
     HealthMax=700.000000
     Health=700
}
