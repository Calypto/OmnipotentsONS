// ============================================================================
// Link Tank beam effect.
// ============================================================================

class HospitalerLinkTurretBeamEffect extends LinkBeamEffect
	notplaceable;


// Instigator (the turret pawn) and its Gun can be None on clients: this beam is
// bAlwaysRelevant, so it reaches clients the turret pawn is not relevant to.
// Then StartEffect/EndEffect, replicated from the server, place and aim the beam.
simulated function SetBeamLocation()
{
	local HospitalerLinkTurretPawn P;

	P = HospitalerLinkTurretPawn(Instigator);
	if ( P == None )
		SetLocation( StartEffect );
	else if ( P.Gun != None )
	{
		StartEffect = P.Gun.WeaponFireLocation;
		SetLocation( StartEffect );
	}
	else
		SetLocation( P.Location );
}

simulated function Vector SetBeamRotation()
{
	local HospitalerLinkTurretPawn P;

	P = HospitalerLinkTurretPawn(Instigator);
	if ( P != None && P.Gun != None )
		SetRotation( P.Gun.WeaponFireRotation );
	else
		SetRotation( Rotator(EndEffect - Location) );
	return Normal(EndEffect - Location);
}

// LinkBeamEffect.Tick reads Instigator.Controller as soon as this returns true
// while Sparks is None. With no Instigator, spawn the sparks here (same distance
// check as stock) and return false, so Tick skips that line.
simulated function bool EffectIsRelevant(vector SpawnLocation, bool bForceDedicated)
{
	if ( Instigator != None )
		return Super.EffectIsRelevant(SpawnLocation, bForceDedicated);
	if ( Sparks == None && Super.EffectIsRelevant(SpawnLocation, bForceDedicated)
		&& CheckMaxEffectDistance(Level.GetLocalPlayerController(), Location) )
		Sparks = Spawn(class'LinkSparks', self);
	return false;
}

simulated function  SetBeamSize(int NumLinks)
{
	mSizeRange[0] = default.mSizeRange[0] * (NumLinks*0.6 + 1);
	mWaveShift = default.mWaveShift * (NumLinks*0.6 + 1);
}



defaultproperties
{
     mSizeRange(0)=20.000000
     /* Defaults from LinkBeamEffect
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
     */
     
     bAlwaysRelevant=True
}
