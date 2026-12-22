class baSentinelSelfDestructThingy extends Actor;

var int Damage;
var float DamageRadius;
var int MomentumTransfer;
var class<DamageType> MyDamageType;
var Controller InstigatorController;

// camera shakes //
var() vector ShakeRotMag;           // how far to rot view
var() vector ShakeRotRate;          // how fast to rot view
var() float  ShakeRotTime;          // how much time to rot the instigator's view
var() vector ShakeOffsetMag;        // max view offset vertically
var() vector ShakeOffsetRate;       // how fast to offset view vertically
var() float  ShakeOffsetTime;       // how much time to offset view

//The blasts outlast the Sentinel, which is the instigator if its owner was dead, so pass on the owner as well.
simulated function HurtRadius( float DamageAmount, float DamageRadius, class<DamageType> DamageType, float Momentum, vector HitLocation )
{
	local actor Victims;
	local float damageScale, dist;
	local vector dir;

	if( bHurtEntry )
		return;

	bHurtEntry = true;
	foreach VisibleCollidingActors( class 'Actor', Victims, DamageRadius, HitLocation )
	{
		if( (Victims != self) && (Victims.Role == ROLE_Authority) && (!Victims.IsA('FluidSurfaceInfo')) )
		{
			dir = Victims.Location - HitLocation;
			dist = FMax(1,VSize(dir));
			dir = dir/dist;
			damageScale = 1 - FMax(0,(dist - Victims.CollisionRadius)/DamageRadius);

			if(Instigator == None || Instigator.Controller == None)
				Victims.SetDelayedDamageInstigatorController(InstigatorController);

			Victims.TakeDamage
			(
				damageScale * DamageAmount,
				Instigator,
				Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * dir,
				(damageScale * Momentum * dir),
				DamageType
			);

			if (Vehicle(Victims) != None && Vehicle(Victims).Health > 0)
				Vehicle(Victims).DriverRadiusDamage(DamageAmount, DamageRadius, InstigatorController, DamageType, Momentum, HitLocation);
		}
	}
	bHurtEntry = false;
}

auto state Dying
{
	function BeginState()
	{
		ShakeView();
	}

	function ShakeView()
	{
		local Controller C;
		local PlayerController PC;
		local float Dist, Scale;

		for(C = Level.ControllerList; C != None; C = C.NextController)
		{
			PC = PlayerController(C);

			if(PC != None && PC.ViewTarget != None)
			{
				Dist = VSize(Location - PC.ViewTarget.Location);

				if(Dist < DamageRadius * 2.0)
				{
					if (Dist < DamageRadius)
						Scale = 1.0;
					else
						Scale = (DamageRadius * 2.0 - Dist) / DamageRadius;

					C.ShakeView(ShakeRotMag * Scale, ShakeRotRate, ShakeRotTime, ShakeOffsetMag * Scale, ShakeOffsetRate, ShakeOffsetTime);
				}
			}
		}
	}

Begin:
	Spawn(class'baSentinelSelfDestructEmitter',,,, Rot(0, 16384, 0));
	MakeNoise(1.0);
	HurtRadius(Damage, DamageRadius*0.125, MyDamageType, MomentumTransfer, Location);
	Sleep(0.5);
	HurtRadius(Damage, DamageRadius*0.300, MyDamageType, MomentumTransfer, Location);
	Sleep(0.2);
	HurtRadius(Damage, DamageRadius*0.475, MyDamageType, MomentumTransfer, Location);
	Sleep(0.2);
	HurtRadius(Damage, DamageRadius*0.650, MyDamageType, MomentumTransfer, Location);
	Sleep(0.2);
	HurtRadius(Damage, DamageRadius*0.825, MyDamageType, MomentumTransfer, Location);
	Sleep(0.2);
	HurtRadius(Damage, DamageRadius*1.000, MyDamageType, MomentumTransfer, Location);
	Destroy();
}

defaultproperties
{
     Damage=250
     DamageRadius=2000.000000
     MomentumTransfer=200000
     MyDamageType=Class'SENTINELSTEROIDS.baDamTypeSentinelExplosion'
     ShakeRotMag=(Z=250.000000)
     ShakeRotRate=(Z=2500.000000)
     ShakeRotTime=6.000000
     ShakeOffsetMag=(Z=10.000000)
     ShakeOffsetRate=(Z=200.000000)
     ShakeOffsetTime=10.000000
     DrawType=DT_None
     RemoteRole=ROLE_None
     LifeSpan=5.000000
}
