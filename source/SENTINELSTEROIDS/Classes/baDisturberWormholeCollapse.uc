//=============================================================================
// baDisturberWormholeCollapse
// http://come.to/MrEvil
//=============================================================================
class baDisturberWormholeCollapse extends Emitter;

defaultproperties
{
     Begin Object Class=SpriteEmitter Name=SpriteEmitter0
         FadeIn=True
         RespawnDeadParticles=False
         UniformSize=True
         FadeInEndTime=0.500000
         MaxParticles=50
         StartLocationShape=PTLS_Sphere
         SphereRadiusRange=(Min=600.000000,Max=600.000000)
         StartSizeRange=(X=(Min=3.000000,Max=7.000000))
         DrawStyle=PTDS_Brighten
         Texture=Texture'EmitterTextures.Flares.EFlareR2'
         LifetimeRange=(Min=1.200000,Max=1.200000)
         StartVelocityRadialRange=(Min=460.000000,Max=500.000000)
         GetVelocityDirectionFrom=PTVD_AddRadial
     End Object
     Emitters(0)=SpriteEmitter'SENTINELSTEROIDS.baDisturberWormholeCollapse.SpriteEmitter0'

     Begin Object Class=SpriteEmitter Name=SpriteEmitter1
         FadeOut=True
         RespawnDeadParticles=False
         UseSizeScale=True
         UseRegularSizeScale=False
         UniformSize=True
         FadeOutStartTime=0.500000
         MaxParticles=1
         SizeScale(1)=(RelativeTime=1.000000,RelativeSize=1.000000)
         StartSizeRange=(X=(Min=600.000000,Max=600.000000))
         Texture=Texture'EmitterTextures.Flares.EFlareB2'
         LifetimeRange=(Min=1.000000,Max=1.000000)
         InitialDelayRange=(Min=0.600000,Max=0.600000)
     End Object
     Emitters(1)=SpriteEmitter'SENTINELSTEROIDS.baDisturberWormholeCollapse.SpriteEmitter1'

     AutoDestroy=True
     bNoDelete=False
     LifeSpan=5.000000
}
