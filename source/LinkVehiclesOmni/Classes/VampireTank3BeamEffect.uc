
#exec obj load File=LinkScorpion3Tex.utx
class VampireTank3BeamEffect extends LinkBeamEffect;

var byte LitSoundVolume;	// SoundVolume that offsets the engine dimming the hum by LightBrightness/255

var VampireTank3Gun VampTankGun;

replication
{
    unreliable if (Role == ROLE_Authority)
		VampTankGun;
}

// VampTankGun is None on a client until the gun actor (and the reference to it) has replicated,
// and stays None while the vehicle isn't relevant. Until then the beam starts at the server's
// replicated StartEffect, which the server never sends to the driver, so the driver uses the vehicle.
simulated function SetBeamLocation()
{
	if ( VampTankGun != None )
	{
		VampTankGun.CalcWeaponFire();
		StartEffect = VampTankGun.WeaponFireLocation;
		SetLocation( StartEffect );
	}
	else if ( Instigator != None && Instigator.IsLocallyControlled() )
		SetLocation( Instigator.Location );
	else
		SetLocation( StartEffect );
	/*
    else
    {
		if ( Instigator.IsFirstPerson() )
        {
            if ( (Instigator.Weapon == None) || Instigator.Weapon.WeaponCentered() || (Instigator.Weapon.Instigator == None) )
 		        SetLocation( Instigator.Location );
            else
				SetLocation(Instigator.Weapon.GetEffectStart() - 60 * vector(Instigator.Controller.Rotation));
        }
        else
        {
            Attachment = xPawn(Instigator).WeaponAttachment;
            if ( Attachment != None && (Level.TimeSeconds - Attachment.LastRenderTime) < 1 )
                SetLocation( Attachment.GetTipLocation() );
            else
                SetLocation( Instigator.Location + Normal(EndEffect - Instigator.Location) * 25.0 );
        }
        if ( Role == ROLE_Authority ) // what clients will use if their instigator is not relevant yet
            StartEffect = Location;
    }
	*/
}


simulated function  SetBeamSize(int NumLinks)
{
	mSizeRange[0] = default.mSizeRange[0] * (NumLinks*0.6 + 1);
	mWaveShift = default.mWaveShift * (NumLinks*0.6 + 1);
}

simulated function Vector SetBeamRotation()
{
	local vector BeamDir;

	BeamDir = Normal(EndEffect - Location);
	if ( VampTankGun != None )
		SetRotation( VampTankGun.WeaponFireRotation );
	else
		SetRotation( Rotator(BeamDir) );	// no gun yet (see SetBeamLocation): aim at the beam's end
	mSpawnVecA = EndEffect;
	return BeamDir;
}

simulated function Tick(float dt)
{
    local float LocDiff, RotDiff, WiggleMe,ls;
    local int c, n;
    local Vector BeamDir, HitLocation, HitNormal;
    local actor HitActor;
	local PlayerController P;
    if ( Role == ROLE_Authority && (Instigator == None || Instigator.Controller == None) )
    {
        Destroy();
        return;
    }

	// set beam start location
	SetBeamLocation();
	BeamDir = SetBeamRotation();

	if ( Level.NetMode != NM_DedicatedServer )
	{
		if ( (Instigator != None) && !Instigator.IsFirstPerson() )
		{
			if ( MuzFlash == None )
				MuzFlash = Spawn(class'LinkMuzFlashBeam3rd', self);
		}
		else if ( MuzFlash != None )
			MuzFlash.Destroy();

		if ( Sparks == None && EffectIsRelevant(EndEffect, false) )
		{
			P = Level.GetLocalPlayerController();
			if ( (P == Instigator.Controller) || CheckMaxEffectDistance(P, Location) )
				Sparks = Spawn(class'VampireTank3SparksPurple', self);
		}
	}
    //ls = class'LinkFire'.default.LinkScale[Min(Links,5)];  // not linkstacking
    ls = 1;

    if ( Links != OldLinks || LinkColor != OldLinkColor || MuzFlash != OldMuzFlash )
    {
        // beam size
        mSizeRange[0] = default.mSizeRange[0]  * (ls*0.6 + 1);

        mWaveShift = default.mWaveShift  * (ls*0.6 + 1);

        // create/destroy children
        NumChildren = Min(Links+1, MAX_CHILDREN);
		if ( Level.NetMode != NM_DedicatedServer )
		{
			for (c=0; c<MAX_CHILDREN; c++)
			{
				if ( c < NumChildren && !Level.bDropDetail && Level.DetailMode != DM_Low )
				{
					if ( Child[c] == None )
						Child[c] = Spawn(class'VampireTank3BeamChild', self);

					Child[c].mSizeRange[0] =  7.0 * (NumChildren - c);
				}
				else if ( Child[c] != None )
					Child[c].Destroy();
			}
		}

        if ( LinkColor == 0 )
        {
            if ( Links > 0 )
            {
                Skins[0] = FinalBlend'LinkScorpion3Tex.LinkBeamPurpleFB';//was yellow
                if ( MuzFlash != None )
					MuzFlash.Skins[0] = Texture'XEffectMat.link_muz_yellow';
                LightHue = 40;
            }
            else
            {
                Skins[0] = FinalBlend'LinkScorpion3Tex.LinkBeamPurpleFB'; //green
                if ( MuzFlash != None )
	                MuzFlash.Skins[0] = Texture'LinkScorpion3Tex.link_muz_purple';
                LightHue = 179;
            }
        }
        else if ( LinkColor == 1 )
        {
            Skins[0] = FinalBlend'XEffectMat.LinkBeamRedFB';
            if ( MuzFlash != None )
				MuzFlash.Skins[0] = Texture'XEffectMat.link_muz_red';
            LightHue = 0;
        }
        else
        {
            Skins[0] = FinalBlend'XEffectMat.LinkBeamBlueFB';
            if ( MuzFlash != None )
	            MuzFlash.Skins[0] = Texture'XEffectMat.link_muz_blue';
            LightHue = 160;
        }

		if ( MuzFlash != None )
		{
			MuzFlash.mSizeRange[0] = MuzFlash.default.mSizeRange[0] * (ls*0.5 + 1);
			MuzFlash.mSizeRange[1] = MuzFlash.mSizeRange[0];
		}

        LightBrightness = 180 + 40*ls;
        LightRadius = 6 + 3*ls;

        if ( Sparks != None )
        {
            Sparks.SetLinkStatus(Links, (LinkColor > 0), ls);
            Sparks.bHidden = (LinkColor > 0);
            Sparks.LightHue = LightHue;
            Sparks.LightBrightness = LightBrightness;
            Sparks.LightRadius = LightRadius - 3;
        }

        if ( LinkColor > 0 && LinkedPawn != None )
        {
            if ( (ProtSphere == None) && (Level.NetMode != NM_DedicatedServer) )
            {
                ProtSphere = Spawn(class'LinkProtSphere');
                if (LinkColor == 2)
                    ProtSphere.Skins[0] = Texture'XEffectMat.link_muz_blue';
            }
        }

        // The beam carries its own hum, so it starts and stops with the beam on every client at no
        // extra replication cost. (It used to sit on the driver pawn, which only net-updates 5x/sec in a vehicle.)
        if ( Level.NetMode != NM_DedicatedServer )
        {
            AmbientSound = class'LinkFire'.default.BeamSounds[Min(Links,3)];
            // The engine multiplies a lit actor's ambient volume by LightBrightness/255; undo that while lit.
            LitSoundVolume = Min(255, default.SoundVolume * 255 / LightBrightness);
        }

        OldLinks		= Links;
        OldLinkColor	= LinkColor;
		OldMuzFlash		= MuzFlash;
    }

    if ( Level.bDropDetail || Level.DetailMode == DM_Low )
    {
		bDynamicLight = false;
        LightType = LT_None;
        SoundVolume = default.SoundVolume;
    }
    else if ( bDynamicLight )
    {
        LightType = LT_Steady;
        SoundVolume = LitSoundVolume;
    }

    if ( LinkedPawn != None )
    {
        EndEffect = LinkedPawn.Location + LinkedPawn.EyeHeight*Vect(0,0,0.5) - BeamDir*30.0;
    }

    mSpawnVecA = EndEffect;

    mWaveLockEnd = bLockedOn || (LinkColor > 0);

    // magic wiggle code
    if ( bLockedOn || (LinkColor > 0) )
    {
        mWaveAmplitude = FMax(0.0, mWaveAmplitude - (mWaveAmplitude+5)*4.0*dt);
    }
    else
    {
        LocDiff			= VSize((Location - PrevLoc) * Vect(1,1,5));
        RotDiff			= VSize(Vector(Rotation) - Vector(PrevRot));
        WiggleMe		= FMax(LocDiff*0.02, RotDiff*4.0);
        mWaveAmplitude	= FMax(1.0, mWaveAmplitude - mWaveAmplitude*1.0*dt);
        mWaveAmplitude	= FMin(16.0, mWaveAmplitude + WiggleMe);
    }

    PrevLoc = Location;
    PrevRot = Rotation;

    for (c=0; c<NumChildren; c++)
    {
        if ( Child[c] != None )
        {
            n = c+1;
            Child[c].SetLocation( Location );
            Child[c].SetRotation( Rotation );
            Child[c].mSpawnVecA		= mSpawnVecA;
            Child[c].mWaveShift		= mWaveShift*0.6;
            Child[c].mWaveAmplitude = n*4.0 + mWaveAmplitude*((16.0-n*4.0)/16.0);
            Child[c].mWaveLockEnd	= (LinkColor > 0); //mWaveLockEnd;
            Child[c].Skins[0]		= Skins[0];
			if(Links > 0)
			{
				Child[c].Skins[0]=FinalBlend'LinkScorpion3Tex.LinkBeamOrangeFB';			
				}
        }
    }

    if ( Sparks != None )
    {
        Sparks.SetLocation( EndEffect - BeamDir*10.0 );
        if ( bHitSomething )
            Sparks.SetRotation( Rotation);
        else
            Sparks.SetRotation( Rotator(-BeamDir) );
        Sparks.mRegenRange[0] = Sparks.DesiredRegen;
        Sparks.mRegenRange[1] = Sparks.DesiredRegen;
        Sparks.bDynamicLight = true;
    }

    if ( LinkColor > 0 && LinkedPawn != None )
    {
        if ( ProtSphere != None )
        {
            ProtSphere.SetLocation( EndEffect );
            ProtSphere.SetRotation( Rotation );
            ProtSphere.bHidden = false;
            if ( LinkedPawn.IsFirstPerson() )
                ProtSphere.mSizeRange[0] = 20.0;
            else
                ProtSphere.mSizeRange[0] = 35.0;
            ProtSphere.mSizeRange[1] = ProtSphere.mSizeRange[0];
        }
    }
    else
    {
        if ( ProtSphere != None )
			ProtSphere.bHidden = true;
    }
    if ( bHitSomething && (Level.NetMode != NM_DedicatedServer) && (Level.TimeSeconds - ScorchTime > 0.07) )
    {
		ScorchTime = Level.TimeSeconds;
		HitActor = Trace(HitLocation, HitNormal, EndEffect + 100*BeamDir, EndEffect - 100*BeamDir, true);
		if ( (HitActor != None) && HitActor.bWorldGeometry )
			spawn(class'LinkScorch',,,HitLocation,rotator(-HitNormal));
	}
}

simulated function bool CheckMaxEffectDistance(PlayerController P, vector SpawnLocation)
{
	return !P.BeyondViewDistance(SpawnLocation,1000);
}

defaultproperties
{
     AmbientSound=Sound'WeaponSounds.LinkGun.BLinkGunBeam1'
     // bFullVolume: like the old driver-pawn hum, ignore the player's Ambient Volume setting (at 0 the engine never starts the sound)
     bFullVolume=True
     SoundVolume=122	// matches the old pawn hum: Pawn.AmbientSoundScaling 0.8 * 240/400
     LitSoundVolume=122
     SoundRadius=160.000000
     Skins(0)=FinalBlend'LinkScorpion3Tex.LinkBeamPurpleFB'
     
     
     mParticleType=PT_Beam
     mMaxParticles=6
     mRegenDist=65.000000
     mSpinRange(0)=45000.000000
     mSizeRange(0)=26.000000
     mColorRange(0)=(B=240,G=240,R=240)
     mColorRange(1)=(B=240,G=240,R=240)
     mAttenuate=False
     mAttenKa=0.000000
     mWaveFrequency=0.060000
     mWaveAmplitude=12.000000
     mWaveShift=100000.000000
     mBendStrength=6.000000
     // defaults from LinkBeamEffect
     /*
     mParticleType=PT_Beam
     mMaxParticles=3
     mRegenDist=65.000000
     mSpinRange(0)=45000.000000
     mSizeRange(0)=11.000000
     mColorRange(0)=(B=240,G=240,R=240)
     mColorRange(1)=(B=240,G=240,R=240)
     mAttenuate=False
     mAttenKa=0.000000
     mWaveFrequency=0.060000
     mWaveAmplitude=8.000000
     mWaveShift=100000.000000
     mBendStrength=3.000000
     */
}
