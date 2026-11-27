//=============================================================================
// ForceRing (ShieldGun).
//=============================================================================
class baPOWe extends xEmitter;

defaultproperties
{
     mParticleType=PT_Disc
     mStartParticles=2
     mMaxParticles=200
     mLifeRange(0)=1.250000
     mLifeRange(1)=2.250000
     mRegenRange(0)=0.100000
     mSpeedRange(0)=250.000000
     mSpeedRange(1)=150.000000
     mPosRelative=True
     mSizeRange(0)=1.000000
     mSizeRange(1)=2.000000
     mGrowthRate=200.000000
     mColorRange(0)=(B=32,R=32)
     mColorRange(1)=(B=132,R=132)
     mAttenKa=0.000000
     Physics=PHYS_Trailer
     Skins(0)=Texture'XEffectMat.Shock.shock_ring_b'
     Style=STY_Additive
}
