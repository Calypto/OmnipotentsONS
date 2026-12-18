//--------------------------------------------------------------
// Blue team smoke trail for the guided warheads.
// Copy of XEffects.RedeemerTrail with only the ColorScale entries tinted:
// subobjects in defaultproperties don't inherit from the parent's, so both
// emitters are declared in full.
//--------------------------------------------------------------
class ArbalestWarheadTrailBlue extends RedeemerTrail;

#exec OBJ LOAD FILE=EpicParticles.utx

defaultproperties
{
     Begin Object Class=SpriteEmitter Name=BlueTrailCore
         UseColorScale=True
         ColorScale(0)=(Color=(B=255,G=80,R=20))
         ColorScale(1)=(RelativeTime=0.200000,Color=(B=255,G=150,R=80))
         ColorScale(2)=(RelativeTime=1.000000,Color=(B=255,G=85,R=25))
         FadeInEndTime=0.050000
         CoordinateSystem=PTCS_Relative
         StartLocationShape=PTLS_Sphere
         SphereRadiusRange=(Min=2.000000,Max=2.000000)
         SpinParticles=True
         StartSpinRange=(X=(Min=0.250000,Max=0.250000))
         UseSizeScale=True
         UseRegularSizeScale=False
         SizeScale(0)=(RelativeSize=1.000000)
         SizeScale(1)=(RelativeTime=1.000000,RelativeSize=1.500000)
         StartSizeRange=(X=(Min=10.000000,Max=10.000000),Y=(Min=10.000000,Max=10.000000),Z=(Min=5.000000,Max=5.000000))
         UniformSize=True
         Texture=Texture'EpicParticles.Smoke.Smokepuff2'
         LifetimeRange=(Min=0.300000,Max=0.300000)
         StartVelocityRange=(X=(Min=-125.000000,Max=-150.000000),Y=(Min=-20.000000,Max=20.000000),Z=(Min=-20.000000,Max=20.000000))
         StartVelocityRadialRange=(Min=-10.000000,Max=-10.000000)
         Name="BlueTrailCore"
     End Object
     Emitters(0)=SpriteEmitter'ArbalestsV2Omni.ArbalestWarheadTrailBlue.BlueTrailCore'

     Begin Object Class=SpriteEmitter Name=BlueTrailSmoke
         Acceleration=(Z=50.000000)
         UseColorScale=True
         ColorScale(0)=(Color=(B=255,G=110,R=40))
         ColorScale(1)=(RelativeTime=0.125000,Color=(B=255,G=110,R=40,A=190))
         ColorScale(2)=(RelativeTime=0.500000,Color=(B=215,G=140,R=95,A=255))
         ColorScale(3)=(RelativeTime=1.000000,Color=(B=100,G=65,R=50,A=255))
         FadeOut=True
         FadeInEndTime=0.500000
         FadeIn=True
         MaxParticles=80
         StartLocationOffset=(X=-16.000000)
         StartLocationRange=(X=(Min=-16.000000,Max=16.000000))
         SpinParticles=True
         SpinsPerSecondRange=(X=(Min=-0.200000,Max=0.200000))
         StartSpinRange=(X=(Max=1.000000))
         UseSizeScale=True
         UseRegularSizeScale=False
         SizeScale(0)=(RelativeSize=1.000000)
         SizeScale(1)=(RelativeTime=1.000000,RelativeSize=2.000000)
         StartSizeRange=(X=(Min=20.000000,Max=20.000000),Y=(Min=20.000000,Max=20.000000))
         UniformSize=True
         InitialParticlesPerSecond=40.000000
         AutomaticInitialSpawning=False
         DrawStyle=PTDS_AlphaBlend
         Texture=Texture'EpicParticles.Smoke.Smokepuff'
         LifetimeRange=(Min=1.000000,Max=1.000000)
         Name="BlueTrailSmoke"
     End Object
     Emitters(1)=SpriteEmitter'ArbalestsV2Omni.ArbalestWarheadTrailBlue.BlueTrailSmoke'
}
