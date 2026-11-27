//=============================================================================
// baFireEmitter - Fire, fire!
// http://DDG.o-f.com
//=============================================================================
class baFireEmitter extends xEmitter;

var int FireDensity;
var bool bNeverDropDetail;

//This broke after the v2225 patch. It is now necessary to set the default values instead of the current ones, which is not really a problem, but annoying.
function PreBeginPlay()
{
	if(!bNeverDropDetail && Level.bDropDetail)
		FireDensity *= 0.6;

	FireDensity = FMax(FireDensity, 1);
	Default.mStartParticles = FireDensity;
	Default.mPosDev.X = FMin(FireDensity * 15, 50);
	Default.mAttenKa = FMin(FireDensity * 0.07, 0.2);
}

defaultproperties
{
     FireDensity=2
     bNeverDropDetail=True
     mRegen=False
     mStartParticles=2
     mLifeRange(0)=1.600000
     mLifeRange(1)=1.700000
     mPosDev=(X=30.000000)
     mSpeedRange(0)=0.000000
     mSpeedRange(1)=0.100000
     mPosRelative=True
     mRandOrient=True
     mSpinRange(0)=-180.000000
     mSpinRange(1)=180.000000
     mSizeRange(0)=1.000000
     mSizeRange(1)=1.000000
     mGrowthRate=120.000000
     mAttenKa=0.100000
     mNumTileColumns=4
     mNumTileRows=4
     mLifeColorMap=Texture'XEffects.BiolifeMap_t'
     RemoteRole=ROLE_DumbProxy
     LifeSpan=1.700000
     Skins(0)=Texture'VMParticleTextures.PowerNodeEXP.powerNodeEXPredTEX'
     Style=STY_Additive
}
