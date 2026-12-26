// ============================================================================
// Link Tank weapon.
// ============================================================================
class VampireTank3SecondaryTurret extends ONSWeapon;

// ============================================================================
// Properties
// ============================================================================

// 0 = Red, 1 = Blue
var() array<Material> LinkSkin_Gold, LinkSkin_Green, LinkSkin_Red, LinkSkin_Blue;
var() int LinkBeamSkin;
var() sound LinkedFireSound;

// CPed from LinkFire
var(LinkBeam) class<VampireTank3TurretBeamEffect>	BeamEffectClass;
var(LinkBeam) Sound	MakeLinkSound;
var(LinkBeam) float LinkBreakDelay;
var(LinkBeam) float MomentumTransfer;
var(LinkBeam) class<DamageType> AltDamageType;
var(LinkBeam) int AltDamage;
var(LinkBeam) String MakeLinkForce;
var(LinkBeam) float LinkFlexibility;
var(LinkBeam) float VehicleDamageMult;
var(LinkBeam) float LinkMultiplierCap;
var(LinkBeam) bool  bLinkHealMultiplier;    // scale team healing (vehicles, nodes/cores) by linkers
var(LinkBeam) float LinkHealMultiplier;     // heal bonus per linker
var(LinkBeam) float LinkHealMultiplierCap;  // max total heal scale

var float LinkMultiplier;  // linkers increase factor, not used in vampire, but will leave the code just in case want to add it back
var VampireTank3TurretBeamEffect Beam;
var float SelfHealMultiplier; 
var config int VehicleHealScore;
var VampireTank3 MyVampireTank;  // need reference to it to healit
var float RangeExtPerLink;

// ============================================================================
// Internal vars
// ============================================================================
//var LinkBeamEffect			Beam;

// CPed from LinkFire
var float	UpTime;
var Pawn	LockedPawn;
var float	LinkBreakTime;

var bool bInitAimError;
var		bool bDoHit;
var		bool bFeedbackDeath;
var		bool bLinkFeedbackPlaying;
var		bool bStartFire;

var rotator DesiredAimError, CurrentAimError;

var bool bBeaming;							// True if utilizing alt-fire

// ============================================================================
replication
// ============================================================================
{
	reliable if (Role == ROLE_Authority)
		Beam;
	unreliable if (Role == ROLE_Authority && bNetDirty)
    bBeaming;
}

simulated function UpdatePrecacheMaterials()
{
	Super.UpdatePrecacheMaterials();
	
	// this stuff should be covered by LinkGun anyway
//	Level.AddPrecacheMaterial(Texture'XEffectMat.Link.link_beam_green');  // hard-coded texture reference
//	Level.AddPrecacheMaterial(MapperSpecifiedMaterial);          // specified by mapper in UnrealEd
}

simulated function UpdatePrecacheStaticMeshes()
{
	Super.UpdatePrecacheStaticMeshes();
//	Level.AddPrecacheStaticMesh(StaticMesh'MyStaticMesh');
}

simulated function PostNetBeginPlay()
{
	//if(VampireTank3(Owner) != None)
	//	MyVampireTank = VampireTank3(ONSWeaponPawn(Owner).VehicleBase);
	
	
	Super.PostNetBeginPlay();
}

// ============================================================================
// CanAttack
// Stock ONSWeapon.CanAttack (projectile, partial path only since others may move out of the way), with the
// friendly-in-the-way trace run from the tank (Base): plasma bolts and the beam pass through their own
// hull, so bots shouldn't treat it as a teammate blocking the shot.
// ============================================================================
function bool CanAttack(Actor Other)
{
	local Vector HitLocation, HitNormal;
	local Actor HitActor, Tracer;

	if (Instigator == None || Instigator.Controller == None || VSize(Instigator.Location - Other.Location) > MaxRange()
		|| !Instigator.Controller.LineOfSightTo(Other))
		return false;

	CalcWeaponFire();
	Tracer = Base;
	if (Tracer == None)
		Tracer = self;
	HitActor = Tracer.Trace(HitLocation, HitNormal,
		WeaponFireLocation + FMin(FMax(0.5 * ProjectileClass.default.Speed, 300), VSize(Other.Location - Location))
			* Normal(Other.Location + Other.CollisionHeight * vect(0,0,0.8) - Location),
		WeaponFireLocation, true);

	return HitActor == None || HitActor == Other || Pawn(HitActor) == None || Pawn(HitActor).Controller == None
		|| !Instigator.Controller.SameTeamAs(Pawn(HitActor).Controller);
}




// ============================================================================
// The shooter's client plays its own fire sound, so it has to swap it as well.
// SpawnProjectile only does it on the server, for everyone else.
// ============================================================================
simulated event OwnerEffects()
{
	local VampireTank3 Tank;

	if (Role < ROLE_Authority)
	{
		if (ONSWeaponPawn(Owner) != None)
			Tank = VampireTank3(ONSWeaponPawn(Owner).VehicleBase);
		if (Tank != None && Tank.Links > 0)
			FireSoundClass = LinkedFireSound;
		else
			FireSoundClass = default.FireSoundClass;
	}

	Super.OwnerEffects();
}

// ============================================================================
// Spawn projectile. Adjust link properties if needed.
// ============================================================================
function Projectile SpawnProjectile(class<Projectile> ProjClass, bool bAltFire)
{
	local Projectile SpawnedProjectile;
	local int NumLinks;

  //log("VampireTank3SecondaryTurret VT="$VampireTank3(ONSWeaponPawn(Owner).VehicleBase));

	if (ONSWeaponPawn(Owner) != None && VampireTank3(ONSWeaponPawn(Owner).VehicleBase) != None)
		NumLinks = VampireTank3(ONSWeaponPawn(Owner).VehicleBase).Links;
	else
		NumLinks = 0;

  //log("VampireTank3SecondaryTurret NumLinks="$NumLinks);
	// Swap out fire sound
	if (NumLinks > 0)
		FireSoundClass = LinkedFireSound;
	else
		FireSoundClass = default.FireSoundClass;

	SpawnedProjectile = Super.SpawnProjectile(ProjClass, bAltFire);
	if (SpawnedProjectile != None)
	{
		  		  // can we change color here? yes we can set RGB values  WHY DID THIS SUDDENLY stop working on server?!
		  		  /* subclassed the color server issues
		  PROJ_LinkTurret_Plasma(SpawnedProjectile).Plasma.Emitters[0].ColorScale[0].Color = class'Canvas'.static.MakeColor( 136, 14, 79);
   		PROJ_LinkTurret_Plasma(SpawnedProjectile).Plasma.Emitters[0].ColorScale[1].Color = class'Canvas'.static.MakeColor( 136, 14, 79);

    	PROJ_LinkTurret_Plasma(SpawnedProjectile).Plasma.Emitters[1].ColorScale[0].Color = class'Canvas'.static.MakeColor( 124, 10, 2);
    	PROJ_LinkTurret_Plasma(SpawnedProjectile).Plasma.Emitters[1].ColorScale[1].Color = class'Canvas'.static.MakeColor( 0, 77, 64);

    	PROJ_LinkTurret_Plasma(SpawnedProjectile).Plasma.Emitters[2].ColorScale[0].Color = class'Canvas'.static.MakeColor(74,20,140); //74,20,140
    	PROJ_LinkTurret_Plasma(SpawnedProjectile).Plasma.Emitters[2].ColorScale[1].Color = class'Canvas'.static.MakeColor( 74,20,140);
  		*/
  		
  		VampireTank3ProjectileSmall(SpawnedProjectile).Links = NumLinks;
  		VampireTank3ProjectileSmall(SpawnedProjectile).LinkAdjust();  //sets size based on links.
  		
	}

	return SpawnedProjectile;
}

// ============================================================================
// Spawn/find link beam
// ============================================================================
function SpawnBeamEffect(Vector Start, Rotator Dir, Vector HitLocation, Vector HitNormal, int ReflectNum)
{
	//local VampireTank3TurretBeamEffect ThisBeam;
	//local VampireTank3TurretBeamEffect FoundBeam;

	//if (VampireTank3(Owner) != None)
	//	FoundBeam = VampireTank3(Owner).Beam;

	//if (FoundBeam == None || FoundBeam.bDeleteMe)
	//{
	//	foreach DynamicActors(class'VampireTank3TurretBeamEffect', ThisBeam)
	//		if (ThisBeam.Instigator == Instigator)
	//			FoundBeam = ThisBeam;
	//}

	//if (FoundBeam == None)
	//{
	//	FoundBeam = Spawn(BeamEffectClass, Owner,,WeaponFireLocation);
	//	if (VampireTank3(Owner) != None) VampireTank3(Owner).Beam = FoundBeam;
	//}


	if (Beam == None)
	  {
	  	Beam = Spawn(BeamEffectClass, Owner,,WeaponFireLocation);
	  	//log("Spawned Beam="$Beam,'VampTankSpawnBeamEffect');
	  	//if (VampireTank3(Owner) != None) VampireTank3(Owner).Beam = FoundBeam;
	  }


	bDoHit = true;
	UpTime = AltFireInterval + 0.1;
}

simulated function ClientStartFire(Controller C, bool bAltFire)
{
	//log(self@"client start fire alt"@bAltFire,'KDebug');
	Super.ClientStartFire(C, bAltFire);

	// Write UpTime here in the client
	if (bAltFire && Role < ROLE_Authority)
	{
		UpTime = AltFireInterval + 0.1;
//		log("UpTime is now"@UpTime,'KDebug');
	}
}

// ============================================================================
// Cease fire, destroy link beam
// ============================================================================
function WeaponCeaseFire(Controller C, bool bWasAltFire)
{
	//local VampireTank3TurretBeamEffect Beam;

	//if (VampireTank3(Owner) != None)
	//	Beam = VampireTank3(Owner).Beam;
	//log(self@"WeaponCeaseFire, bWasAltFire"@bWasAltFire,'VampireTankDebug');
  Super.WeaponCeaseFire(C, bWasAltFire);
	
	if (bWasAltFire && Beam != None)
	{
		Beam.Destroy();
		Beam = None;
		if (VampireTank3(Owner) != None)
		{
			//VampireTank3(Owner).Beam = None;
			bBeaming = false;
		}
		SetLinkTo(None);

		// Can't link if there's no beam
		if (VampireTank3(Owner) != None)
		{
			//log(Level.TimeSeconds@Self@"Set Link Tank bLinking to FALSE in WeaponCeaseFire",'KDebug');
			VampireTank3(Owner).bLinking = false;
		}
	}
}

// ============================================================================
// ModeTick -- Maintain alt-firing link beam.
// Mostly c/p'd from LinkFire and modified accordingly to work with ONSWeapon
// ============================================================================
simulated event Tick(float dt)
{
	local Vector StartTrace, EndTrace, V, X, Y, Z;
	local Vector HitLocation, HitNormal, EndEffect;
	local Actor Other;
	local Rotator Aim;
	
	//local float Step, ls;
	//local bot B;
	local bool bIsHealingObjective;
	local int AdjustedDamage, NumLinks;
	//local LinkBeamEffect LB;
	local DestroyableObjective HealObjective;
	local Vehicle LinkedVehicle;
	local float BeamDamageScale;
	local Pawn P;
	local ONSWeaponPawn WP;

	//local VampireTank3TurretBeamEffect Beam;

	//log(self@"tick beam"@Beam@"uptime"@UpTime@"role"@Role,'KDebug');

	// No Super.Tick(): ONSWeapon has no script Tick and Actor.Tick is an empty event.

	// Nothing to maintain without a beam. Covers clients too, which otherwise ran
	// CalcWeaponFire() and a full BeamTrace() every frame while the turret was idle.
	if (Beam == None)
	{
		bInitAimError = true;
		return;
	}

	// We're not a LinkGun, so we don't need this
	//LinkGun = LinkGun(Weapon);
	// Instead let's get a reference to our LinkTank
	// This is easily changed over if I decide I want to recode the Link Badger based off this code
	//log(Level.TimeSeconds@self@"TICK -- Owner"@Owner@"LinkTank of Owner"@VampireTank3(Owner),'KDebug');

	// The gun is bone-attached to its tank; Base replicates to every client (Owner only to the owning one).
	// Read Links directly: GetLinks() isn't simulated, so clients got 0 and drew the beam without RangeExtPerLink.
	MyVampireTank = VampireTank3(Base);
	if (MyVampireTank != None)
		NumLinks = MyVampireTank.Links;

	//if (Role < ROLE_Authority)
	//	log(Level.TimeSeconds@self@"TICK -- Role"@Role@"LinkBeam"@Beam,'KDebug');

	//if (MyVampireTank != None && MyVampireTank.GetLinks() < 0) 	{
        //log("warning:"@Instigator@"linktank had"@LinkTank.GetLinks()@"links");
  //      MyVampireTank.ResetLinks();
  // }

    if ( (UpTime > 0.0) || (Role < ROLE_Authority) )     {
//		log("warning: logspam ahead",'KDebug');
//		log("UpTime -= dt",'KDebug');
		UpTime -= dt;

		// FireStart begins at WeaponFireLocation
		//log("CalcWeaponFire",'KDebug');
		CalcWeaponFire();
//		log("GetAxes",'KDebug');
		GetAxes( WeaponFireRotation, X, Y, Z );
//		log("StartTrace = WeaponFireLocation",'KDebug');
		StartTrace = WeaponFireLocation;
//		log("TraceRange = default.TraceRange + NumLinks*250",'KDebug');
		TraceRange = default.TraceRange + NumLinks*RangeExtPerLink;

//		log("if role < role authority then do shit",'KDebug');
		// Get client LockedPawn
		if ( Role < ROLE_Authority )
        {
			//log(Level.TimeSeconds@self@"looking for a beam current beam"@beam,'KDebug');
			
			/*
			if ( Beam == None )
				ForEach DynamicActors(class'LinkBeamEffect', LB )
				{
					//log(self@"in tick check linkbeam"@LB@"instigator"@LB.Instigator@"vs our instigator"@Instigator@"and possibly our driver"@Vehicle(Owner).Driver@"also the link beams' bdelete is"@LB.bDeleteMe,'KDebug');
					//log("also our owner is"@owner@"and our owner's owner is"@owner.owner@"and our instigator is"@instigator@"and our instigator's owner is"@instigator.owner,'KDebug');
					//if ( !LB.bDeleteMe && (LB.Instigator != None) && (LB.Instigator == Instigator) )
					//log(self@"check beam"@lb@"owner"@lb.owner@"our owner"@owner@"instigator"@instigator,'KDebug');
					//if ( !LB.bDeleteMe && (LB.Instigator != None) && (LB.Owner == Owner) )
					if (VampireTank3TurretBeamEffect(LB) != None && VampireTank3TurretBeamEffect(LB).WeaponOwner == self)
					{
						log("and now it's ours",'KDebug');
						Beam = LB;
						break;
					}
				}
			*/

			if ( Beam != None ) LockedPawn = Beam.LinkedPawn;
			//log("in tick found beam"@beam@"locked onto"@LockedPawn,'KDebug');
		}

		// If we're locked onto a pawn increase our trace distance
      if ( LockedPawn != None ) TraceRange *= 1.5;

	
		if ( LockedPawn != None )
		{
			EndTrace = LockedPawn.Location + LockedPawn.BaseEyeHeight*Vect(0,0,0.5); // beam ends at approx gun height
			if ( Role == ROLE_Authority )
			{
				V = Normal(EndTrace - StartTrace);
				if ( (V dot X < LinkFlexibility) || LockedPawn.Health <= 0 || LockedPawn.bDeleteMe || (VSize(EndTrace - StartTrace) > 1.5 * TraceRange) )
				{				SetLinkTo( None ); 				}
			}
		}


        if ( LockedPawn == None )
        {
	        if (Role == ROLE_Authority)
	        	Aim = AdjustAim(true);
	        else
	        	Aim = WeaponFireRotation;

            X = Vector(Aim);
            EndTrace = StartTrace + TraceRange * X;
        }

        // Trace from the tank (Base) so the beam passes through its own hull
        Other = class'LinkTank3Gun'.static.BeamTrace(self, HitLocation, HitNormal, EndTrace, StartTrace, BeamDamageScale, Base);
        if ( Other != None && Other != Instigator )
			     EndEffect = HitLocation;
		    else
			     EndEffect = EndTrace;

		    if ( Beam != None )	Beam.EndEffect = EndEffect;

				if ( Role < ROLE_Authority ) return;
		
		if ( Other != None && Other != Instigator )
		{
			// Resolve the hit to the pawn it would link: weapon pawn -> its vehicle, driver -> the vehicle
			// being driven, non-pawn part (shield, attachment) -> the vehicle it's based on or owned by
			P = Pawn(Other);
			if ( P == None )
			{
				P = Vehicle(Other.Base);
				if ( P == None )
					P = Vehicle(Other.Owner);
			}
			else
			{
				WP = ONSWeaponPawn(P);
				if ( WP != None && WP.VehicleBase != None )
					P = WP.VehicleBase;
				else if ( P.DrivenVehicle != None )
					P = P.DrivenVehicle;
			}

			if ( LockedPawn != None && (P == LockedPawn || Other == LockedPawn || Other.Base == LockedPawn || Other.Owner == LockedPawn) )
			{
				// Beam is on the link target or a part of it (driver, gunner seat, attached shield): keep the link
				LinkBreakTime = LinkBreakDelay;
			}
			else if ( P != None && P != MyVampireTank && IsLinkable(P) )
			{
				// target can be linked to
				SetLinkTo( P );
				if ( LockedPawn != None )
					LinkBreakTime = LinkBreakDelay;
			}
			else
			{
				// stop linking
				if ( LockedPawn != None )
				{
					if ( LinkBreakTime <= 0.0 )
						SetLinkTo( None );
					else
						LinkBreakTime -= dt;
				}

				// beam is updated every frame, but damage is only done based on the firing rate
				if ( bDoHit )
				{
					if ( Beam != None )
						Beam.bLockedOn = false;

					Instigator.MakeNoise(1.0);

					if ( !Other.bWorldGeometry )
					{
						// While the link is held (LinkBreakDelay grace) the beam neither heals nodes nor does damage
						if ( LockedPawn == None )
						{
							HealObjective = DestroyableObjective(Other);
							if ( HealObjective == None )
								HealObjective = DestroyableObjective(Other.Owner);
							if ( HealObjective != None && HealObjective.TeamLink(Instigator.GetTeamNum()) )
							{
								MyVampireTank.bLinking = true;
								bIsHealingObjective = true;
								AdjustedDamage = AdjustLinkDamage( NumLinks, None, AltDamage ); // no vehicle damage mult on healing, passing in None deactivates.
								if (bLinkHealMultiplier && NumLinks > 0)
									AdjustedDamage *= FMin(LinkHealMultiplier * NumLinks + 1, LinkHealMultiplierCap);
								HealObjective.HealDamage(AdjustedDamage, Instigator.Controller, DamageType);
							}
							else
							{
								AdjustedDamage = AdjustLinkDamage( NumLinks, Other, AltDamage ) * BeamDamageScale;
								Other.TakeDamage(AdjustedDamage, Instigator, HitLocation, MomentumTransfer*X, AltDamageType);
								if (MyVampireTank != None && MyVampireTank.Health < MyVampireTank.HealthMax && (ONSPowerCore(HealObjective) == None || ONSPowerCore(HealObjective).PoweredBy(Team)))
									MyVampireTank.HealDamage(Round(AdjustedDamage * SelfHealMultiplier), Instigator.Controller, DamageType);
							}
						}

						if ( Beam != None )
							Beam.bLockedOn = true;
					}
				}
			}
		}

		// vehicle healing
		LinkedVehicle = Vehicle(LockedPawn);
		
		//log(self@" LinkedVehicle="@LinkedVehicle@" ONSWeaponPawn(Owner).VehicleBase="@ONSWeaponPawn(Owner).VehicleBase);
		// exclude self healing.
		if ( LinkedVehicle != None && bDoHit && (LinkedVehicle != ONSWeaponPawn(Owner).VehicleBase) )
		{
			AdjustedDamage = AdjustLinkDamage( NumLinks, None, AltDamage ) * Instigator.DamageScaling;
			if (bLinkHealMultiplier && NumLinks > 0)
				AdjustedDamage *= FMin(LinkHealMultiplier * NumLinks + 1, LinkHealMultiplierCap);
		
			 if(LinkedVehicle.HealDamage(AdjustedDamage, Instigator.Controller, DamageType))
	     			   if (ONSPlayerReplicationInfo(Instigator.Controller.PlayerReplicationInfo) != None && !LinkedVehicle.IsVehicleEmpty())
                  ONSPlayerReplicationInfo(Instigator.Controller.PlayerReplicationInfo).AddHealBonus(FMin((AdjustedDamage * LinkedVehicle.LinkHealMult) / VehicleHealScore, LInkedVehicle.HealthMax - LinkedVehicle.Health)); 
			//LinkedVehicle.HealDamage(AdjustedDamage, Instigator.Controller, DamageType);
			//if (!LinkedVehicle.HealDamage(AdjustedDamage, Instigator.Controller, DamageType))
			//	LinkGun.ConsumeAmmo(ThisModeNum, -AmmoPerFire);
		}
		if (MyVampireTank != None && bDoHit)
		{
			//log(Level.TimeSeconds@Self@"Set Link Tank bLinking to (LockedPawn != None) || bIsHealingObjective in Tick",'KDebug');
			MyVampireTank.bLinking = (LockedPawn != None) || bIsHealingObjective;
			//log("(This resolved to"@LinkTank.bLinking$")",'KDebug');
		}


		//if ( bShouldStop )
		//	B.StopFiring();
		//else
		//{

		// Beam is created in TraceFire, don't create it again here.

		// beam effect is created and destroyed when firing starts and stops
		//if ( (Beam == None) && bIsFiring )
		//{
		//	Beam = Weapon.Spawn( BeamEffectClass, Instigator );
		//	// vary link volume to make sure it gets replicated (in case owning player changed it client side)
		//	if ( SentLinkVolume == Default.LinkVolume )
		//		SentLinkVolume = Default.LinkVolume + 1;
		//	else
		//		SentLinkVolume = Default.LinkVolume;
		//}

		// Handle color changes
		if ( Beam != None )
		{
			if ( (MyVampireTank != None && MyVampireTank.bLinking) || ((Other != None) && (Instigator.PlayerReplicationInfo.Team != None) && Other.TeamLink(Instigator.PlayerReplicationInfo.Team.TeamIndex)) )
			  	Beam.LinkColor = Instigator.PlayerReplicationInfo.Team.TeamIndex + 1;
			else
					Beam.LinkColor = 0;
			
			Beam.Links = NumLinks;	// the beam effect plays its own hum from this
			bBeaming = true;
			Beam.LinkedPawn = LockedPawn;
			Beam.bHitSomething = (Other != None);
			Beam.EndEffect = EndEffect;
		}

		//}
	}
	
	bDoHit = false;
}
// ============================================



// ============================================================================
// AdjustLinkDamage
// Return adjusted damage based on number of links
// Takes a NumLinks argument instead of an actual LinkGun
// ============================================================================
function float AdjustLinkDamage( int NumLinks, Actor Target, float Damage )
{
	local float AdjDamage;
	
	AdjDamage = Damage * FMin(LinkMultiplier*NumLinks+1,LinkMultiplierCap);
	// no matter how many linkers Multiplier Cap

	if (Target != None && Target.IsA('Vehicle') ) 	AdjDamage *= VehicleDamageMult;
  if (Instigator.HasUDamage()) 	AdjDamage *= 2;
	
	return AdjDamage;
	
}


// ============================================================================
// SetLinkTo
// Add our link to the other pawn
// ============================================================================
function SetLinkTo(Pawn Other, optional bool bHealing)
{
	// Sanity check
	if (LockedPawn != Other)
	{
	    if (LockedPawn != None && MyVampireTank != None)
	    {
			//log(self@"setlinkto"@other@"current"@LockedPawn,'KDebug');
	        RemoveLink(1 + MyVampireTank.GetLinks(), Instigator);

	        if (!bHealing)
	        {
				//log(Level.TimeSeconds@Self@"Set Link Tank bLinking to FALSE in SetLinkTo"@Other,'KDebug');
	        	MyVampireTank.bLinking = false;
	        }
	    }

	    LockedPawn = Other;

	    // Light up panels if linking a node
	    //if (VampireTank3(Owner) != None)
	    //	VampireTank3(Owner).bLinking = bIsHealingObjective;

	    if (LockedPawn != None)
	    {
			if (VampireTank3(Owner) != None)
			{
		        if (!AddLink(1 + MyVampireTank.GetLinks(), Instigator))
		        {
		            bFeedbackDeath = true;
		        }
		        			//log(Level.TimeSeconds@Self@"Set Link Tank bLinking to TRUE in SetLinkTo"@Other,'KDebug');
		        MyVampireTank.bLinking = true;
			}
	
	        LockedPawn.PlaySound(MakeLinkSound, SLOT_None);
	    }
	}   
}

// ============================================================================
// AddLink
// Add our links to the target's LinkGun
// No need to notify other LinkTanks -- they will pick up the link automatically in HealDamage
// (This will also work for other Link Vehicles utilizing the same code)
// c/p'd from LinkFire
// ============================================================================
function bool AddLink(int Size, Pawn Starter)
{
    local Inventory Inv;
    if (LockedPawn != None && !bFeedbackDeath)
    {
        if (LockedPawn == Starter)
        {
            return false;
        }
        else
        {
            Inv = LockedPawn.FindInventoryType(class'LinkGun');
            if (Inv != None)
            {
                if (LinkFire(LinkGun(Inv).GetFireMode(1)).AddLink(Size, Starter))
                    LinkGun(Inv).Links += Size;
                else
                    return false;
            }
        }
    }
    return true;
}

// ============================================================================
// RemoveLink
// Remove our link from the target's LinkGun
// c/p'd from LinkFire
// ============================================================================
function RemoveLink(int Size, Pawn Starter)
{
    local Inventory Inv;
    if (LockedPawn != None && !bFeedbackDeath)
    {
        if (LockedPawn != Starter)
        {
            Inv = LockedPawn.FindInventoryType(class'LinkGun');
            if (Inv != None)
            {
				//log(self@"removing link from"@Inv);
                LinkFire(LinkGun(Inv).GetFireMode(1)).RemoveLink(Size, Starter);
                LinkGun(Inv).Links -= Size;
            }
        }
    }
}

// ============================================================================
// IsLinkable
// More c/p action
// ============================================================================
function bool IsLinkable(Actor Other)
{
    local Pawn P;
    local LinkGun LG;
    local LinkFire LF;
    local int sanity;
    //local ONSVehicle OwnerVehicle;

	
    if ( Other.IsA('Pawn') && Other.bProjTarget )   {
        P = Pawn(Other);
        if ( P.Weapon == None || !P.Weapon.IsA('LinkGun') )
				{
	  			if ( Vehicle(P) != None ) return P.TeamLink( Instigator.GetTeamNum() );
    			return false;
		    }

        // pro-actively prevent link cycles from happening
        LG = LinkGun(P.Weapon);
        LF = LinkFire(LG.GetFireMode(1));
        while ( LF != None && LF.LockedPawn != None && LF.LockedPawn != P && sanity < 32 )
        {
            if ( LF.LockedPawn == Pawn(Owner) )
                return false;

            LG = LinkGun(LF.LockedPawn.Weapon);
            if ( LG == None )
                break;
            LF = LinkFire(LG.GetFireMode(1));
            sanity++;
        }

        return ( Level.Game.bTeamGame && P.GetTeamNum() == Instigator.GetTeamNum() );
    }

    return false;
}




// ============================================================================
// TraceFire
// Only spawns the beam: Tick does the tracing and damage every frame. The stock trace here
// (with its hull offset trace and driver collision toggle) went unused, so it's gone.
// Super is skipped, so force the immediate net update stock TraceFire does (otherwise client beams arrive late).
// ============================================================================
function TraceFire(Vector Start, Rotator Dir)
{
	SpawnBeamEffect(Start, Dir, Start, vect(0,0,0), 0);
	NetUpdateTime = Level.TimeSeconds - 1;
}

// ============================================================================
state ProjectileFireMode
{
	function Fire(Controller C)
	{
		//if (Beam != None)
		//	CeaseFire(C);

		Super.Fire(C);
	}

    function AltFire(Controller C)
    {
		//log(self@"alt-firing",'KDebug');
        FlashMuzzleFlash();

        if (AmbientEffectEmitter != None)
        {
            AmbientEffectEmitter.SetEmitterStatus(true);
        }

        // Play firing noise
        //if (bAmbientFireSound)
        //    AmbientSound = AltFireSoundClass;
        //else
        //   PlayOwnedSound(AltFireSoundClass, SLOT_None, FireSoundVolume/255.0,, FireSoundRadius, FireSoundPitch, False);
				bBeaming=true;
        TraceFire(WeaponFireLocation, WeaponFireRotation);
    }
}

// ============================================================================

defaultproperties
{
    // LinkSkin_Gold(0)=Shader'UT2004Weapons.Shaders.PowerPulseShaderYellow'
    // LinkSkin_Gold(1)=Shader'UT2004Weapons.Shaders.PowerPulseShaderYellow'
    // LinkSkin_Green(0)=Shader'UT2004Weapons.Shaders.PowerPulseShader'
   //  LinkSkin_Green(1)=Shader'UT2004Weapons.Shaders.PowerPulseShader'
     LinkSkin_Red(0)=Shader'UT2004Weapons.Shaders.PowerPulseShaderRed'
     LinkSkin_Blue(1)=Shader'UT2004Weapons.Shaders.PowerPulseShaderBlue'
     LinkBeamSkin=2
     LinkedFireSound=Sound'WeaponSounds.LinkGun.BLinkedFire'
     BeamEffectClass=Class'LinkVehiclesOmni.VampireTank3TurretBeamEffect'
     MakeLinkSound=Sound'WeaponSounds.LinkGun.LinkActivated'
     LinkBreakDelay=0.500000
     MomentumTransfer=2000.000000
     AltDamageType=Class'LinkVehiclesOmni.DamTypeVampireTank3Beam'
     AltDamage=13
     MakeLinkForce="LinkActivated"
     LinkFlexibility=0.550000
     VehicleDamageMult=1.50000
     LinkMultiplier = 0.00000 // No Link Stacking. 12/2024 pooty.
     LinkMultiplierCap = 3.0
     bLinkHealMultiplier=False // team healing (not damage or self-heal) scales with linkers
     LinkHealMultiplier=1.0 // each linker adds 100% healing
     LinkHealMultiplierCap=4.0
     bInitAimError=True
     YawBone="rvGUNTurret"
     PitchBone="rvGUNbody"
     PitchUpLimit=13000
     PitchDownLimit=59000
     WeaponFireAttachmentBone="RVfirePoint"
     RotationsPerSecond=0.500000
     FireInterval=0.250000
     AltFireInterval=0.120000
     FireSoundClass=SoundGroup'WeaponSounds.PulseRifle.PulseRifleFire'
     FireSoundVolume=256.000000
     FireForce="Explosion05"
     DamageMin=0
     DamageMax=0
     TraceRange=6600.000000
     ProjectileClass=Class'LinkVehiclesOmni.VampireTank3ProjectileSmall'
     ShakeRotMag=(X=40.000000)
     ShakeRotRate=(X=2000.000000)
     ShakeRotTime=2.000000
     ShakeOffsetMag=(Y=1.000000)
     ShakeOffsetRate=(Y=-2000.000000)
     ShakeOffsetTime=4.000000
     AIInfo(0)=(bLeadTarget=True,WarnTargetPct=0.990000,RefireRate=0.990000)
     AIInfo(1)=(bInstantHit=True,WarnTargetPct=0.990000,RefireRate=0.990000)
     Mesh=SkeletalMesh'ONSWeapons-A.RVnewGun'
     RedSkin=Texture'LinkScorpion3Tex.TickTex.TickScorpGun'
     BlueSkin=Texture'LinkScorpion3Tex.TickTex.TickScorpGun'
     DrawScale=1.200000
     SoundPitch=112
     SoundRadius=512.000000
     TransientSoundRadius=1024.000000
     SelfHealMultiplier = 1.1
     VehicleHealScore=250.0
     RangeExtPerLink=500
     
}
