//=============================================================================
// RipperTrail
// blue banail TRAIL
//=============================================================================
class baRipperTrail extends pclSmoke;

//#exec OBJ LOAD File=XEffects.utx // it's XEffects.u and it should already be loaded - Wormbo

defaultproperties
{
     mStartParticles=0
     mMaxParticles=14
     mLifeRange(0)=0.400000
     mLifeRange(1)=2.400000
     mRegenRange(0)=60.000000
     mRegenRange(1)=60.000000
     mSpawnVecB=(X=20.000000,Z=0.000000)
     mSizeRange(0)=3.000000
     mSizeRange(1)=4.000000
     mGrowthRate=-0.500000
     mColorRange(0)=(B=255,G=0,R=0)
     mColorRange(1)=(B=0,G=255,R=0)
     mNumTileColumns=1
     mNumTileRows=1
     Physics=PHYS_Trailer
     LifeSpan=2.900000
     Skins(0)=Texture'XEffects.BlueMarker_t'
     Style=STY_Additive
}
