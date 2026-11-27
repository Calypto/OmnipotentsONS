//=============================================================================
// ForceRing (ShieldGun).
//=============================================================================
class baPOW extends xEmitter;

defaultproperties
{
     mParticleType=PT_Disc
     mStartParticles=3
     mMaxParticles=40
     mLifeRange(0)=1.250000
     mLifeRange(1)=1.650000
     mRegenRange(0)=0.100000
     mRegenRange(1)=0.600000
     mSpeedRange(0)=250.000000
     mSpeedRange(1)=250.000000
     mPosRelative=True
     mSizeRange(0)=0.300000
     mSizeRange(1)=0.500000
     mGrowthRate=200.000000
     mColorRange(0)=(B=32,R=32)
     mColorRange(1)=(B=132,R=132)
     mAttenKa=0.000000
     Physics=PHYS_Trailer
     Skins(0)=Texture'XEffectMat.Shock.shock_ring_b'
     Style=STY_Additive
}
