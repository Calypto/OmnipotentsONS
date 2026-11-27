//=============================================================================
// baDisturberWormhole
// http://come.to/MrEvil
//=============================================================================
class baDisturberWormhole extends Emitter;

defaultproperties
{
     Begin Object Class=MeshEmitter Name=MeshEmitter0
         StaticMesh=StaticMesh'ParticleMeshes.Simple.ParticleSphere2'
         UseParticleColor=True
         FadeIn=True
         RespawnDeadParticles=False
         SpinParticles=True
         UseSizeScale=True
         UseRegularSizeScale=False
         AutomaticInitialSpawning=False
         ColorMultiplierRange=(X=(Max=3.000000),Y=(Max=3.000000),Z=(Max=3.000000))
         FadeInEndTime=1.000000
         CoordinateSystem=PTCS_Relative
         MaxParticles=1000
         SpinsPerSecondRange=(X=(Max=0.500000),Y=(Max=0.500000),Z=(Max=0.500000))
         SizeScale(0)=(RelativeSize=1.000000)
         SizeScale(1)=(RelativeTime=1.000000)
         ParticlesPerSecond=5.000000
         InitialParticlesPerSecond=5.000000
         LifetimeRange=(Min=2.000000,Max=2.000000)
         WarmupTicksPerSecond=1.000000
         RelativeWarmupTime=0.500000
     End Object
     Emitters(0)=MeshEmitter'SENTINELSTEROIDS.baDisturberWormhole.MeshEmitter0'

     Begin Object Class=SpriteEmitter Name=SpriteEmitter0
         UseColorScale=True
         UniformSize=True
         ColorScale(0)=(Color=(B=255,G=255,R=255))
         ColorScale(1)=(RelativeTime=0.500000,Color=(B=153,G=153,R=153))
         ColorScale(2)=(RelativeTime=1.000000,Color=(B=255,G=255,R=255))
         ColorScaleRepeats=0.100000
         CoordinateSystem=PTCS_Relative
         MaxParticles=1
         StartSizeRange=(X=(Min=300.000000,Max=300.000000))
         DrawStyle=PTDS_Brighten
         Texture=Texture'EmitterTextures.Flares.EFlareB2'
         LifetimeRange=(Min=1.000000,Max=1.000000)
         WarmupTicksPerSecond=1.000000
         RelativeWarmupTime=1.000000
     End Object
     Emitters(1)=SpriteEmitter'SENTINELSTEROIDS.baDisturberWormhole.SpriteEmitter0'

     bNoDelete=False
}
