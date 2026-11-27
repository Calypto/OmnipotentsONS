class baBUZZSAW extends weapon;

simulated function BringUp(optional Weapon PrevWeapon)
{
   local int Mode;
   local pawn p;
   p=instigator;

    if (ClientState == WS_Hidden)
    {
        PlayOwnedSound(SelectSound, SLOT_Interact,,,,, false);
		ClientPlayForceFeedback(SelectForce);  // jdf

        if (Instigator.IsLocallyControlled())
        {
            if (HasAnim(SelectAnim))
                PlayAnim(SelectAnim, SelectAnimRate, 0.0);
        }

        ClientState = WS_BringUp;
        SetTimer(1.5, false);
    }
    for (Mode = 0; Mode < NUM_FIRE_MODES; Mode++)
	{
		FireMode[Mode].bIsFiring = false;
		FireMode[Mode].HoldTime = 0.0;
		FireMode[Mode].bServerDelayStartFire = false;
		FireMode[Mode].bServerDelayStopFire = false;
		FireMode[Mode].bInstantStop = false;
	}
	   if ( (PrevWeapon != None) && PrevWeapon.HasAmmo() && !PrevWeapon.bNoVoluntarySwitch )
		OldWeapon = PrevWeapon;
	else
		OldWeapon = None;

   if(p!=none)
   {
      if (ROLE ==ROLE_Authority)
      {
          p.groundspeed=p.default.groundspeed*2;
          p.jumpz=p.default.jumpz*2;
          p.airspeed=p.default.airspeed*2;
      }

   }


}

simulated function weapontick(float dt)
{
   super.tick(dt);
   //player needs to drop flag for balance reasons. 5% change per tick.
   if (Instigator.PlayerReplicationInfo.HasFlag != None && frand()<0.05)
       Instigator.PlayerReplicationInfo.HasFlag.Drop(0.5 * Instigator.Velocity);

//   if(Instigator.groundspeed <= Instigator.default.groundspeed){
//      if(Instigator!=none)
//      {
//         Instigator.groundspeed=Instigator.default.groundspeed*2;
//         Instigator.jumpz=Instigator.default.jumpz*2;
//         Instigator.airspeed=Instigator.default.airspeed*2;
//         }
//   }

}


simulated function bool PutDown()
{
    local int Mode;
    local pawn p;
    p=instigator;

    if (ClientState == WS_BringUp || ClientState == WS_ReadyToFire)
    {
        if (!Instigator.PendingWeapon.bForceSwitch)
        {
            for (Mode = 0; Mode < NUM_FIRE_MODES; Mode++)
            {
                if (FireMode[Mode].bFireOnRelease && FireMode[Mode].bIsFiring)
                    return false;
            }
        }

        if (Instigator.IsLocallyControlled())
        {
            for (Mode = 0; Mode < NUM_FIRE_MODES; Mode++)
            {
                if (FireMode[Mode].bIsFiring)
                    ClientStopFire(Mode);
            }

            if (ClientState != WS_BringUp && HasAnim(PutDownAnim))
                PlayAnim(PutDownAnim, PutDownAnimRate, 0.0);
        }
        ClientState = WS_PutDown;

        SetTimer(1.4, false);
    }
    for (Mode = 0; Mode < NUM_FIRE_MODES; Mode++)
    {
		FireMode[Mode].bServerDelayStartFire = false;
		FireMode[Mode].bServerDelayStopFire = false;
	}
    Instigator.AmbientSound = None;
    OldWeapon = None;
    if(p!=none)
    {
       if (ROLE ==ROLE_Authority)
       {
           p.groundspeed=p.default.groundspeed;
           p.jumpz=p.default.jumpz;
           p.airspeed=p.default.airspeed;
       }

    }

    return true; // return false if preventing weapon switch
}

function byte BestMode()
{
	local float EnemyDist;
	local bot B;

	B = Bot(Instigator.Controller);
	if ( (B == None) || (B.Enemy == None) )
		return 1;

	EnemyDist = VSize(B.Enemy.Location - Instigator.Location);
	if ( EnemyDist > 2 * Instigator.GroundSpeed )
		return 1;
	if ( (B.MoveTarget != B.Enemy) && ((EnemyDist > 0.5 * Instigator.GroundSpeed)
		|| (((B.Enemy.Location - Instigator.Location) Dot vector(Instigator.Rotation)) <= 0)) )
		return 1;
	return 0;
}

function float SuggestAttackStyle()
{
    return 0.8;
}
simulated function bool HasAmmo()
{
   return true;
}

defaultproperties
{
     FireModeClass(0)=Class'SENTINELSTEROIDS.baBUZZSAWslash'
     FireModeClass(1)=Class'SENTINELSTEROIDS.baBUZZSAWslash'
     PutDownAnim="PutDown"
     AIRating=0.400000
     CurrentRating=0.400000
     bMeleeWeapon=True
     Description="THIS PLASMA SAW even though it looks heavy its internal antigravmodule makes it the lightest weapon ever"
     DisplayFOV=70.000000
     Priority=4
     CustomCrosshair=7
     CustomCrossHairTextureName="Crosshairs.HUD.Crosshair_Cross1"
     GroupOffset=2
     PickupClass=Class'SENTINELSTEROIDS.baBUZZSAWpickup'
     PlayerViewOffset=(X=15.000000,Z=-25.000000)
     PlayerViewPivot=(Pitch=400)
     BobDamping=1.700000
     AttachmentClass=Class'SENTINELSTEROIDS.baBUZZSAWattachment'
     IconMaterial=Shader'XGameShaders.WeaponShaders.WeaponEnvShader'
     ItemName="baBUZZSAW"
     LightHue=30
     LightSaturation=150
     LightBrightness=150.000000
     LightRadius=4.000000
     Mesh=SkeletalMesh'SENTINELSTEROIDS.U.B1st'
     UV2Texture=Shader'XGameShaders.WeaponShaders.WeaponEnvShader'
}
