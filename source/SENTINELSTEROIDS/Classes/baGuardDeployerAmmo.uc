class baGuardDeployerAmmo extends Ammunition;

simulated function CheckOutOfAmmo()
{
	if(AmmoAmount <= 0 && Owner != None && Pawn(Owner).Weapon != None)
		Pawn(Owner).Weapon.OutOfAmmo();
}

defaultproperties
{
     MaxAmmo=200
     InitialAmount=31
     PickupClass=Class'SENTINELSTEROIDS.baGuardDeployerAmmoPickup'
     IconMaterial=Texture'EXTREMES.Misc.DeployerIcons'
     IconCoords=(X1=155,Y1=25,X2=256,Y2=90)
     ItemName="baGuardian Deployer Ammo"
}
