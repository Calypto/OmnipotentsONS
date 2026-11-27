//=============================================================================
// baSentinelMotors - Increases rotation speed.
// http://come.to/MrEvil
//=============================================================================
class baSentinelWepMotors extends baSentinelUpgrade;

var bool bmini, bflame;

function InitFor(baSentinel S)
{
	Super.InitFor(S);
        
        if(baSentinel != None)
        {
        if(bmini)
       	S.SWeapon.FireRate -= 0.06;
        Return;

        if(bFlame)
        S.SWeapon.FireRate -= baSentinel.SWeapon.Default.FireRate;
        return;

        S.SWeapon.FireRate -= 0.16;
        return;
        }
}

function RemoveUpgrade(optional bool bRemoveAll)
{
	if(baSentinel != None)
	{
		baSentinel.SWeapon.FireRate = baSentinel.SWeapon.Default.FireRate;
	}

	Super.RemoveUpgrade(bRemoveAll);
}

defaultproperties
{
     AmmoCost=30
     UpgradeName="EnhancedCoolantSystem"
     Description="Top-of-the-line coolant system; far more efficient than the standard electric motors. Fitted with these, a Sentinel will be able to aim faster and more accurately than before.||It is recommeded that the motors are fed with a high-quality dog food once a week. The estimated lifespan is 20 years, although some degredation in performace can be expected past 15 years."
     ActivateSound=SoundGroup'WeaponSounds.Translocator.TranslocatorHoverModule'
}
