class baSentinelFireProj extends baFireProj;

var int RealSpeed;

simulated function PostNetBeginPlay()
{
	Velocity = RealSpeed * Vector(Rotation);
	Acceleration = Velocity / 1.5;
}

function Timer()
{
	local Pawn P;
	local baCooker Inv;

	//Flames expand with time.
	SetCollisionSize(CollisionRadius + 2.5, CollisionHeight + 2.5);

	//Simple damage radius.
	if(Role == ROLE_Authority)
	{
		//Damage reduces with distance.
		Damage = Max(Default.Damage * Sqrt(Default.CollisionHeight / CollisionHeight), 1);
		HurtRadius(Damage, CollisionRadius * 5, MyDamageType, MomentumTransfer, Location);
	}

	//Setting people on fire is handled here.
	if(Role == ROLE_Authority && bDoTouch)
	{
		foreach TouchingActors(class'Pawn', P)
		{
			if(P.Health > 0 && P != Instigator && (!Level.Game.bTeamGame || !P.Controller.SameTeamAs(InstigatorController)))
			{
				P.CreateInventory("SENTINELSTEROIDS.baCooker");
				Inv = baCooker(P.FindInventoryType(class'SENTINELSTEROIDS.baCooker'));

				if(Inv != None)
				{
					Inv.DamageType = myDamageType;
					Inv.Chef = Instigator;
					Inv.ChefController = InstigatorController;
					Inv.DamageDealt = 0;
					Inv.Temperature += 0.6;
					Inv.WaitTime = 0;
				}
			}
		}
	}

	bDoTouch = !bDoTouch;
}

//Sentinels don't damage their owner or themselves.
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
		// don't let blast damage affect fluid - VisibleCollisingActors doesn't really work for them - jag
		if(Victims != self && Victims.Role == ROLE_Authority && !Victims.IsA('FluidSurfaceInfo') && Victims != Instigator && Victims != Owner)
		{
			dir = Victims.Location - HitLocation;
			dist = FMax(1,VSize(dir));
			dir = dir/dist;

			if(Instigator == None || Instigator.Controller == None)
				Victims.SetDelayedDamageInstigatorController(InstigatorController);

			if(Victims == Instigator)
				damageScale = 0;
			else
				damageScale = 1 - FMax(0,(dist - Victims.CollisionRadius)/DamageRadius);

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

defaultproperties
{
     RealSpeed=500
     Speed=1000.000000
}
