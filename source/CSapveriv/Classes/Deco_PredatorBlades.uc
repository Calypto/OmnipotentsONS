//=============================================================================
// PredatorBladesDeco.
//=============================================================================
class Deco_PredatorBlades extends Decoration;

var bool bLeftBladeBroke;
var bool bRightBladeBroke;
var bool bClientLeftBladeBroke;
var bool bClientRightBladeBroke;
var bool bFrontBladeBroke;
var bool bRearBladeBroke;
var bool bClientFrontBladeBroke;
var bool bClientRearBladeBroke;

var() sound BladeBreakSound;
// Damage attributes.
var   float    Damage;
var	  float	   DamageRadius;
var   float	   MomentumTransfer; // Momentum magnitude imparted by impacting projectile.
var   class<DamageType>	   MyDamageType;
var Controller	InstigatorController;

var Actor LastTouched;
var Actor HurtWall;
var float MaxEffectDistance;
var float BladeInstigatorDamage;  // when blades to damage to others vehicle takes some damage.

replication
{
    reliable if (bNetDirty && Role == ROLE_Authority)
        bClientLeftBladeBroke, bClientRightBladeBroke,bClientFrontBladeBroke,bClientRearBladeBroke;
}
simulated function PostBeginPlay()
{

    if ( Role == ROLE_Authority && Instigator != None && Instigator.Controller != None )
    	InstigatorController = Instigator.Controller;
    super.PostBeginPlay();
}

singular function BaseChange();

/* HurtRadius()
 Hurt locally authoritative actors within the radius.
*/


simulated function HurtRadius( float DamageAmount, float DamageRadius, class<DamageType> DamageType, float Momentum, vector HitLocation )
{
	local actor Victims;
	local float damageScale, dist;
	local vector dir;

	if ( bHurtEntry )
		return;

	bHurtEntry = true;
	foreach VisibleCollidingActors( class 'Actor', Victims, DamageRadius, HitLocation )
	{
		// don't let blast damage affect fluid - VisibleCollisingActors doesn't really work for them - jag
		if( (Victims != self) && (Hurtwall != Victims) && (Victims.Role == ROLE_Authority) && !Victims.IsA('FluidSurfaceInfo') )
		{
		    if (Vehicle(Victims) != None )
		        return;

			dir = Victims.Location - HitLocation;
			dist = FMax(1,VSize(dir));
			dir = dir/dist;
			damageScale = 1 - FMax(0,(dist - Victims.CollisionRadius)/DamageRadius);
			if ( Instigator == None || Instigator.Controller == None )
				Victims.SetDelayedDamageInstigatorController( InstigatorController );
			if ( Victims == LastTouched )
				LastTouched = None;
			Victims.TakeDamage
			(
				damageScale * DamageAmount,
				Instigator,
				Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * dir,
				(damageScale * Momentum * dir),
				DamageType
			);

		}
	}
	if ( (LastTouched != None) && (LastTouched != self) && (LastTouched.Role == ROLE_Authority) && !LastTouched.IsA('FluidSurfaceInfo') )
	{
		Victims = LastTouched;
		LastTouched = None;
		dir = Victims.Location - HitLocation;
		dist = FMax(1,VSize(dir));
		dir = dir/dist;
		damageScale = FMax(Victims.CollisionRadius/(Victims.CollisionRadius + Victims.CollisionHeight),1 - FMax(0,(dist - Victims.CollisionRadius)/DamageRadius));
		if ( Instigator == None || Instigator.Controller == None )
			Victims.SetDelayedDamageInstigatorController(InstigatorController);
		Victims.TakeDamage
		(
			damageScale * DamageAmount,
			Instigator,
			Victims.Location - 0.5 * (Victims.CollisionHeight + Victims.CollisionRadius) * dir,
			(damageScale * Momentum * dir),
			DamageType
		);
	}

	bHurtEntry = false;
}

simulated function ClientSideTouch(Actor Other, Vector HitLocation)
{
    if(Other.IsA('Vehicle'))
       Other.TakeDamage(Damage/3, instigator, Location, MomentumTransfer * Normal(Velocity), MyDamageType);
	else
    Other.TakeDamage(Damage, instigator, Location, MomentumTransfer * Normal(Velocity), MyDamageType);
    Instigator.TakeDamage(BladeInstigatorDamage, Instigator, HitLocation, Velocity * 100, class'DamType_Crashed');
}


// Traces one blade from the hub to its tip. Returns true if the blade broke.
// Damage is only dealt where it counts (server/standalone): the blades are
// RemoteRole=ROLE_None, so every client runs its own local copy, and there
// Instigator is None (Pawn.PreBeginPlay doesn't run on clients).
simulated function bool CheckBlade(name TipBone, vector BaseLoc, bool bServer)
{
    local vector HitLocation, HitNormal;
    local Actor Victim;

    Victim = Trace(HitLocation, HitNormal, GetBoneCoords(TipBone).Origin, BaseLoc);
    if (Victim == None || !Victim.bBlockActors)
        return false;

    if (Pawn(Victim) != None && Vehicle(Victim) == None)
    {
        if (bServer)
            Victim.TakeDamage(1000, Instigator, HitLocation, Velocity * 100, class'DamType_PredatorBlades');
        return false;
    }

    BladeBreakOff();
    if (bServer && Instigator != None)
        Instigator.TakeDamage(BladeInstigatorDamage, Instigator, HitLocation, Velocity * 100, class'DamType_Crashed');
    return true;
}

simulated function Tick(float DT)
{
    local vector BaseLoc;
    local bool bServer;

    if (bLeftBladeBroke && bRightBladeBroke && bFrontBladeBroke && bRearBladeBroke)
    {
        Disable('Tick');
        return;
    }

    bServer = (Level.NetMode != NM_Client);
    BaseLoc = GetBoneCoords('BladeAttMain').Origin;

    // a broken blade damages the vehicle, which may kill it and destroy us
    if (!bLeftBladeBroke && CheckBlade('LeftBlade', BaseLoc, bServer))
    {
        bLeftBladeBroke = true;
        if (bDeleteMe)
            return;
    }
    if (!bRightBladeBroke && CheckBlade('RightBlade', BaseLoc, bServer))
    {
        bRightBladeBroke = true;
        if (bDeleteMe)
            return;
    }
    if (!bFrontBladeBroke && CheckBlade('FrontBlade', BaseLoc, bServer))
    {
        bFrontBladeBroke = true;
        if (bDeleteMe)
            return;
    }
    if (!bRearBladeBroke && CheckBlade('BackBlade', BaseLoc, bServer))
        bRearBladeBroke = true;
}

simulated function BladeBreakOff()
{
    PlaySound(BladeBreakSound, SLOT_None, 2.0,,,, False);

}

defaultproperties
{
     BladeBreakSound=Sound'ONSVehicleSounds-S.RV.RVBladeBreakOff'
     Damage=175.000000
     DamageRadius=256.000000
     MomentumTransfer=200000.000000
     BladeInstigatorDamage=10
     MyDamageType=Class'CSAPVerIV.DamType_PredatorBlades'
     bStatic=False
     bStasis=False
     RemoteRole=ROLE_None
     Mesh=SkeletalMesh'APVerIV_Anim.PBladesB'
     Style=STY_Additive
     bShouldBaseAtStartup=False
     bHardAttach=True
     CollisionRadius=256.000000
     CollisionHeight=4.000000
     bUseCylinderCollision=True
     Mass=0.000000
}
