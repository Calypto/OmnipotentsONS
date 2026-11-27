class baDisturberSteam extends xEmitter;

function PostBeginPlay()
{
	PlaySound(sound'GeneralAmbience.steamfx4');
}

defaultproperties
{
     mRegen=False
     mStartParticles=50
     mDelayRange(1)=1.000000
     mLifeRange(0)=0.500000
     mLifeRange(1)=0.750000
     mRegenRange(0)=50.000000
     mRegenRange(1)=50.000000
     mSpeedRange(0)=100.000000
     mSpeedRange(1)=150.000000
     mPosRelative=True
     mSizeRange(0)=5.000000
     mGrowthRate=30.000000
     mNumTileColumns=4
     mNumTileRows=4
     LifeSpan=1.000000
     Skins(0)=Texture'EmitterTextures.MultiFrame.smoke_a'
     Style=STY_Translucent
}
