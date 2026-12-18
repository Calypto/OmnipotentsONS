class ArbalestRocketLauncherBomb extends ONSMASRocketPack;

var int firemode;
var int maxfiremode;
var Array<String> FireModeNames;

replication
{
  reliable if(Role == Role_Authority) 
           firemode;
}

function Projectile SpawnProjectile(class<Projectile> ProjClass, bool bAltFire)
{
    local Projectile P;
    local ONSWeaponPawn WeaponPawn;
    local vector StartLocation, HitLocation, HitNormal, Extent;

    if (bDoOffsetTrace)
    {
       	Extent = ProjClass.default.CollisionRadius * vect(1,1,0);
        Extent.Z = ProjClass.default.CollisionHeight;
       	WeaponPawn = ONSWeaponPawn(Owner);
    	if (WeaponPawn != None && WeaponPawn.VehicleBase != None)
    	{
    		if (!WeaponPawn.VehicleBase.TraceThisActor(HitLocation, HitNormal, WeaponFireLocation, WeaponFireLocation + vector(WeaponFireRotation) * (WeaponPawn.VehicleBase.CollisionRadius * 1.5), Extent))
			StartLocation = HitLocation;
		else
			StartLocation = WeaponFireLocation + vector(WeaponFireRotation) * (ProjClass.default.CollisionRadius * 1.1);
	}
	else
	{
		if (!Owner.TraceThisActor(HitLocation, HitNormal, WeaponFireLocation, WeaponFireLocation + vector(WeaponFireRotation) * (Owner.CollisionRadius * 1.5), Extent))
			StartLocation = HitLocation;
		else
			StartLocation = WeaponFireLocation + vector(WeaponFireRotation) * (ProjClass.default.CollisionRadius * 1.1);
	}
    }
    else
    	StartLocation = WeaponFireLocation;

    P = spawn(ProjClass, self, , StartLocation, WeaponFireRotation);

    if (P != None)
    {
        if (bInheritVelocity)
            P.Velocity = Instigator.Velocity;

        FlashMuzzleFlash();

        if (bAltFire)
        {
            if (bAmbientAltFireSound)
                AmbientSound = AltFireSoundClass;
            else
                PlayOwnedSound(AltFireSoundClass, SLOT_None, FireSoundVolume/255.0,, AltFireSoundRadius,, false);
        }
        else
        {
            if (bAmbientFireSound)
                AmbientSound = FireSoundClass;
            else
                PlayOwnedSound(FireSoundClass, SLOT_None, FireSoundVolume/255.0,, FireSoundRadius,, false);
        }
    }

    return P;
}



state ProjectileFireMode
{
	function Fire(Controller C)
	{
		local ArbalestRocketBombPrime R;
		local float BestAim, BestDist;
		local ArbalestGuidedWarhead M;
		local PlayerController Possessor;
		local class<ArbalestGuidedWarhead> WarheadClass;
		local ArbalestBomb V;

		// Guided warheads need a human to steer them. Bots (or a player-less fire)
		// fall back to the homing rockets: an unpossessed warhead would just blow up
		// right above the vehicle on its first Tick.
		Possessor = PlayerController(C);
		if (firemode == 2)
			WarheadClass = Class'ArbalestGuidedWarhead';
		else if (firemode == 3)
			WarheadClass = Class'ArbalestIncendiaryGuidedWarhead';
		else if (firemode == 4)
			WarheadClass = Class'ArbalestClusterGuidedWarhead';

		if (WarheadClass == None || Possessor == None)
		{
			R = ArbalestRocketBombPrime(SpawnProjectile(ProjectileClass, False));
			if (R != None)
			{
				if (Possessor == None)
					R.HomingTarget = C.Enemy;
				else
				{
					BestAim = LockAim;
					R.HomingTarget = C.PickTarget(BestAim, BestDist, vector(WeaponFireRotation), WeaponFireLocation, MaxLockRange);
				}
			}
			return;
		}

		M = Spawn(WarheadClass, Self,, Location + vect(0,0,256), C.Rotation);
		if (M == None)
			return;

		M.OldPawn = Instigator;
		V = ArbalestBomb(Instigator);
		if (V != None)
		{
			V.SavedCameraRotation = C.Rotation;
			V.CameraRestoreCount++;
		}
		Possessor.bAltFire = 0;
		if (Instigator.InCurrentCombo())
			Possessor.Adrenaline = 0;
		Possessor.UnPossess();
		Instigator.SetOwner(Possessor);
		Instigator.PlayerReplicationInfo = Possessor.PlayerReplicationInfo;
		Possessor.Possess(M);
		M.Velocity = M.AirSpeed * vector(M.Rotation);
		M.Acceleration = M.Velocity;
		if (Possessor.PlayerReplicationInfo != None)
			M.MyTeam = Possessor.PlayerReplicationInfo.Team;
	}

	function AltFire(Controller C)
    	{
		firemode++;
		if (firemode>maxfiremode)
			firemode=1;
    	}
}

event bool AttemptFire(Controller C, bool bAltFire)
{
  	if(Role != ROLE_Authority || bForceCenterAim)
		return False;
	
	if (!bAltFire && FireCountdown <= 0)
	{
		CalcWeaponFire();
		if (bCorrectAim)
			WeaponFireRotation = AdjustAim(bAltFire);
		if (Spread > 0)
			WeaponFireRotation = rotator(vector(WeaponFireRotation) + VRand()*FRand()*Spread);

        	DualFireOffset *= -1;

		Instigator.MakeNoise(1.0);
		FireCountdown = FireInterval;
		Fire(C);

		AimLockReleaseTime = Level.TimeSeconds + FireCountdown * FireIntervalAimLock;

		return True;
	}

	/* Disabled because we fire alt-fire once per click
	if (bAltFire && FireCountdown <= 0)
	{
		FireCountdown = 0.25;
		AltFire(C);
		return True;
	}
	*/

	return false;
}

defaultproperties
{
     FireMode=1
     maxfiremode=4
     FireModeNames(0)="AA Rockets"
     FireModeNames(1)="Weak Redeemers"
     FireModeNames(2)="Incendiary Missile"
     FireModeNames(3)="Cluster Bomb"
     FireInterval=0.500000
     AltFireInterval=2.000000
     FireSoundClass=Sound'ONSVehicleSounds-S.AVRiL.AvrilFire01'
     ProjectileClass=Class'ArbalestsV2Omni.ArbalestRocketBombPrime'
}
