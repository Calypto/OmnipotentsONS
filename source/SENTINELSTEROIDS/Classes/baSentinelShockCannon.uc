//=============================================================================
// SentinelShockCannon - Does combos.
// http://come.to/MrEvil
//=============================================================================
class baSentinelShockCannon extends baSentinelWeapon;

var() class<ShockBeamEffect> BeamEffectClass;

var() float TraceRange;
var() int Damage;
var() float Momentum;
var() class<DamageType> DamageType;

var() sound BeamFireSound;

var ShockProjectile ComboTarget;
var float ComboDist, LastComboDist;

//So the Sentinel knows when it can fire.
function float MaxRange()
{
	return TraceRange;
}

function Projectile FireAt(vector Start, vector BarrelDir, vector Aim)
{
	Start += vect(0, 6, 0) >> rotator(Aim);
	ComboTarget = ShockProjectile(Super.FireAt(Start, BarrelDir, Aim));

	if(ComboTarget != None)
		GotoState('WaitForCombo');

	return ComboTarget;
}

function Projectile DoCombo(vector Start, vector BarrelDir, vector Aim)
{
	local Vector HitLocation, HitNormal;
	local Actor A;
	local ShockBeamEffect Beam;

	if(AmmoAmount < 1)
		return None;

	AmmoAmount -= AmmoPerFire;

	SetTeam();
	PlaySound(BeamFireSound);
	baSentinel.MakeNoise(Loudness);
	FlashCount++;

	if(Level.NetMode != NM_DedicatedServer)
		FlashMuzzleFlash();

	foreach TraceActors(class'Actor', A, HitLocation, HitNormal, Start + Aim * TraceRange, Start)
	{
		if(A == None)
			continue;

		if(A.bWorldGeometry)
			break;

		//Don't hit ownbaShield or instigator or self.
		if(A == baSentinel || (A.Owner == baSentinel && !A.IsA('Projectile')) || A == baSentinel.Instigator)
			continue;

		if(!A.bProjTarget)
			continue;

		A.TakeDamage(Damage, baSentinel.Instigator, HitLocation, Momentum * Aim, DamageType);
		break;
	}

	Start += (BarrelDir * ProjSpawnOffset) - (vect(0, 6, 0) >> rotator(Aim));

	Beam = Spawn(BeamEffectClass,,, Start, rotator(HitLocation - Start));
	Beam.Instigator = None;
	Beam.AimAt(HitLocation, HitNormal);

	return None;
}

state WaitForCombo
{
	function BeginState()
	{
		baSentinelController(baSentinel.Controller).bForceTarget = true;
		baSentinel.Controller.Target = ComboTarget;
		ProjectileClass = None; //So the controller knows not to aim ahead.

		ComboDist = VSize(baSentinel.Location - baSentinel.Target.Location);
		SetTimer(0.1, true);
	}

	function EndState()
	{
		local baSentinelController SC;

		SC = baSentinelController(baSentinel.Controller);

		//Already gone if the Sentinel has died.
		if(SC != None)
			SC.bForceTarget = false;

		SetTimer(0.0, false);
		ProjectileClass = Default.ProjectileClass;
	}

	//TODO: Maybe do a trace to set ComboDist, otherwise big pawns may hit the projectile before coming into combo range.
	function Timer()
	{
		local Controller C;
		local baSentinelController SC;

		SC = baSentinelController(baSentinel.Controller);

		//The controller is destroyed as soon as the Sentinel dies, but the pawn and this weapon last another 0.1s.
		if(ComboTarget == None || SC == None)
		{
			GotoState('');
			return;
		}

		//If current target is no longer targetable but there is something else in range, do a combo right away.
		if(!SC.PossiblyTarget(SC.Enemy))
		{
			//Chance that Sentinel will try to combo regardless (may get enemy around corner).
			if(SC.Enemy != None && VSize(ComboTarget.Location - SC.Enemy.Location) < ComboTarget.ComboRadius && Frand() < 0.5)
				baSentinel.FireAt(ComboTarget.Location);
			else if(baSentinel.Target != None) //FireAt needs a target.
			{
				for(C = Level.ControllerList; C != None; C = C.NextController)
				{
					if(C.Pawn != None && VSize(C.Pawn.Location - ComboTarget.Location) < ComboTarget.ComboRadius)
					{
						if(SC.PossiblyTarget(C.Pawn))
						{
							baSentinel.FireAt(ComboTarget.Location);

							//Combo done, the projectile is gone.
							if(ComboTarget == None)
								break;
						}
					}
				}
			}

			GotoState('');
			return;
		}

		SC.Target = ComboTarget;

		LastComboDist = ComboDist;
		ComboDist = VSize(ComboTarget.Location - baSentinel.Target.Location);

		//Not in range yet or too close.
		if(ComboDist > ComboTarget.ComboRadius || VSize(ComboTarget.Location - baSentinel.Location) < 650)
			return;

		//Missed, darn.
		if(VSize(ComboTarget.Location - baSentinel.Location) > VSize(baSentinel.Target.Location - baSentinel.Location) + ComboTarget.ComboRadius)
		{
			GotoState('');
			return;
		}

		//Combo if target is moving away, or if close enough to get good damage.
		if(LastComboDist < ComboDist || ComboDist < ComboTarget.ComboRadius * 0.5)
			baSentinel.FireAt(ComboTarget.Location);

		if(ComboTarget == None)
			GotoState('');
	}

	function Projectile FireAt(vector Start, vector BarrelDir, vector Aim)
	{
		DoCombo(Start, BarrelDir, Aim);
		return None;
	}
}

defaultproperties
{
     BeamEffectClass=Class'XWeapons.ShockBeamEffect'
     TraceRange=10000.000000
     Damage=20
     Momentum=60000.000000
     DamageType=Class'SENTINELSTEROIDS.baDamTypeSentinelShockBeam'
     BeamFireSound=SoundGroup'WeaponSounds.ShockRifle.ShockRifleFire'
     FireRate=1.000000
     FireSound=SoundGroup'WeaponSounds.ShockRifle.ShockRifleAltFire'
     ProjectileClass=Class'SENTINELSTEROIDS.baSentinelShockProjectile'
     ProjSpawnOffset=70.000000
     WeaponAttachmentClass=Class'SENTINELSTEROIDS.baSSRAttachment'
     WeaponOffset=(X=480.000000,Y=85.000000)
     Loudness=1.000000
     MaxAmmo=1
     AmmoAmount=1
     AmmoCost=40
     UpgradeName="Shock Cannon"
     Description="Based on ASMD Shock-Rifle technology licensed from Liandri Corp. The shock cannon has an unlimited supply of ammo thanks to the powerful shock-core.||Care must be taken in its employment due to it having a minimum effective range. In the right circumstances it is a very powerful weapon."
     ActivateSound=Sound'WeaponSounds.ShockRifle.SwitchToShockRifle'
}
