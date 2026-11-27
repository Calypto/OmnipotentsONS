class baBUZZSAWslash extends weaponfire;

#EXEC AUDIO IMPORT FILE="Sounds\bo.wav" NAME="on"
#EXEC AUDIO IMPORT FILE="Sounds\bf.wav" NAME="off"

var class<DamageType> DamageType;       // weapon fire damage type (no projectile, so we put this here)
var int damage;

function DoFireEffect()
{
    Instigator.MakeNoise(1.0);
    //  settimer(0.3,false);
    timer();
}

function timer()
{
	local Vector HitLocation, HitNormal, StartTrace, EndTrace, X,Y,Z;
   local Rotator Aim;
	local Actor Other, blood;

   Weapon.GetViewAxes(X,Y,Z);

    StartTrace = Instigator.Location;
    Aim = AdjustAim(StartTrace, AimError);
    EndTrace = StartTrace + 250 * Vector(Aim);

   foreach weapon.traceactors(class'actor',other,hitlocation,hitnormal,endtrace,starttrace,vect(7,7,7))
   {
      if ( Other != None && Other != Instigator )
      {
         if ( Pawn(Other) != None )
         {
            Other.TakeDamage(Damage, Instigator, HitLocation, x*7000,DamageType);
            blood=Spawn(pawn(Other).BloodEffect,,,hitlocation);
            if (blood!=none){
                blood.LifeSpan=0.5;
            }
         }
         else
         {
            Weapon.PlayOwnedSound(sound'off',SLOT_Interact,TransientSoundVolume,,,1,false);
         }
      }
   }
}

function PlayFiring()
{
         Weapon.PlayAnim('buz',1,0.0);
         Weapon.PlayOwnedSound(sound'ON',SLOT_Interact,TransientSoundVolume,,,1,false);

}

function rotator adjustaim(vector start, float inAimError)
{
   local rotator Aim,EnemyAim;

   if(AIController(instigator.controller)!=none)
   {
      aim=instigator.rotation;
      if(instigator.controller.enemy!=none)
      {
         enemyAim=rotator(instigator.controller.enemy.location-start);
         Aim.pitch=enemyaim.pitch;
      }
      return aim;
   }
   else
      return super.adjustaim(start,inAimError);
}

defaultproperties
{
     DamageType=Class'SENTINELSTEROIDS.badamtypeaBUZZSAW'
     Damage=75
     FireLoopAnim=
     FireEndAnim=
     FireForce="ShieldGunFire"
     AmmoClass=Class'SENTINELSTEROIDS.bameleeammo'
     BotRefireRate=0.500000
}
