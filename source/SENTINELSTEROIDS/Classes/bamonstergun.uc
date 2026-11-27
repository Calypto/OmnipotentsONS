//=============================================================================
// Spliced code from sentinel deployer
// very little was left in so it will only do what its told now.
//=============================================================================
class baMonsterGUN extends EXWoEWeapon;
//Returns a sentinel belonging to the player, or a sentinel belonging to the same team if !bOnlyOwn, or any Sentinel if bAny.

var bot BodgedBot;
var int NextCheckTime;
var vector MarkerLocations[5];
//var() float baREGENPerSecond;

replication
{
	unreliable if(Role == ROLE_Authority)
		MarkerLocations;
}

simulated function PreBeginPlay()
{
        //SetTimer(1.0,true);

	Super.PreBeginPlay();

	if(Role < ROLE_Authority || Level.Game == None)
		return;

	NextCheckTime = Level.TimeSeconds + 1;

}

//function Timer()
//{
//local class<Ammunition> A;
//
//A = GetAmmoClass(0);
//
//  	if (A.AmmoAmount < A.maxAmmo )
//       {
//            A.AmmoAmount = Min( A.AmmoAmount+baREGENPerSecond, A.maxAmmo );
//        }
//
//}

function GiveTo(Pawn Other, optional Pickup Pickup)
{
	Super.GiveTo(Other, Pickup);

	if(Role == ROLE_Authority && Instigator != None && Instigator.Controller.IsA('Bot'))
	{
		NextCheckTime = Level.TimeSeconds + 5; //Never deploy right away.
		BodgedBot = Bot(Instigator.Controller);
	}
}

simulated function babruteok SentinelInRange(float Range, bool bOnlyOwn, optional bool bAny)
{
	local Vector HitLocation, HitNormal;
	local Actor A;
	local Vector X, Y, Z;

	GetViewAxes(X, Y, Z);

	foreach TraceActors(class'Actor', A, HitLocation, HitNormal, Instigator.Location + X * Range, Instigator.Location)
	{
		if(A == None)
			continue;

		if(A.bWorldGeometry)
			return None;

		if(A.IsA('babruteok'))
		{
			if(babruteok(A).InstigatorController == Instigator.Controller)
				return babruteok(A);

			if(!bOnlyOwn && babruteok(A).InstigatorController.SameTeamAs(Instigator.Controller))
				return babruteok(A);

			if(bAny)
				return babruteok(A);
		}
	}

	return None;
}

simulated function bool HasAmmo()
{
	return true;
}

//Make bots really want this.
simulated function float DesireAmmo(class<Inventory> NewAmmoClass, bool bDetour)
{
	local int i;
	local float curr, max;

	for ( i=0; i<2; i++ )
		if ( NewAmmoClass == AmmoClass[i] )
		{
			if ( AmmoMaxed(i) )
				return -100;

			curr = AmmoAmount(i);
			max = MaxAmmo(i);

			return (1 - curr / max) * 100;
		}

	return 0;
}

//Bots should never try to wield the weapon.
function float GetAIRating()
{
	return 0;
}

//Change ammo icon do indicate which type of Sentinel may be spawned.
simulated event WeaponTick(float dt)
{
	local int ViewPitch;
	local class<Ammunition> A;

	ViewPitch = Instigator.GetViewRotation().Pitch;

	A = GetAmmoClass(0);

	if(A != None)
	{
		if(ViewPitch > 1124 && ViewPitch < 31744)
		{
			A.Default.IconCoords.X1 = 280;
			A.Default.IconCoords.X2 = 355;
		}
                else
                if(ViewPitch > 3024 && ViewPitch > 3124)
                {
			A.Default.IconCoords.X1 = 460;
			A.Default.IconCoords.X2 = 500;
		}
                else
		{
			A.Default.IconCoords.X1 = 155;
			A.Default.IconCoords.X2 = 256;
		}
	}

}

simulated function DrawWeaponInfo(Canvas Canvas)
{
	NewDrawWeaponInfo(Canvas, 0);
}

defaultproperties
{
     FireModeClass(0)=Class'SENTINELSTEROIDS.baGuardianFire'
     FireModeClass(1)=Class'SENTINELSTEROIDS.AltbaGuardianFire'
     IdleAnim="Still"
     SelectAnim="Still"
     PutDownAnim="Still"
     SelectSound=Sound'WeaponSounds.Misc.shieldgun_change'
     SelectForce="ShieldGun_change"
     AIRating=1.500000
     CurrentRating=1.500000
     Description="baGuardianDeployer"
     EffectOffset=(X=70.000000,Y=10.000000)
     CustomCrosshair=5
     CustomCrossHairColor=(G=0,R=0)
     CustomCrossHairTextureName="ONSInterface-TX.grenadeLauncherReticle"
     InventoryGroup=0
     GroupOffset=158
     PickupClass=Class'SENTINELSTEROIDS.baGuardianPickup'
     PlayerViewOffset=(X=20.000000,Y=7.000000,Z=-13.000000)
     BobDamping=1.575000
     AttachmentClass=Class'SENTINELSTEROIDS.baGuardianAttachment'
     IconMaterial=Texture'EXTREMES.Misc.DeployerIcons'
     IconCoords=(X1=10,Y1=20,X2=121,Y2=95)
     ItemName="baGuardian Deployer"
     Mesh=SkeletalMesh'Cannons.FloorCannon'
     DrawScale=0.300000
     Skins(0)=Shader'EXTREMES.Cannons.FloorCannonShader'
}
