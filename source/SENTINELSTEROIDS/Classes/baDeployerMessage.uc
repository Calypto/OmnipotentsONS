class baDeployerMessage extends LocalMessage;

var(Messages) string NoDMRepairString, LimitReachedString, InsufficientAmmoString, NoRoomString, TooFarString, NotFlatString, TooFarToRepairString, NoAmmoToRepairString;
var(Messages) string NoAmmoToUpgradeString, ToFarToUpgradeString;

static function string GetString(
	optional int Switch,
	optional PlayerReplicationInfo RelatedPRI_1,
	optional PlayerReplicationInfo RelatedPRI_2,
	optional Object OptionalObject)
{
	if(Switch == 0)
		return Default.NoDMRepairString;
	else if(Switch == 1)
		return Default.LimitReachedString;
	else if(Switch == 2)
		return Default.InsufficientAmmoString;
	else if(Switch == 3)
		return Default.NoRoomString;
	else if(Switch == 4)
		return Default.TooFarString;
	else if(Switch == 5)
		return Default.NotFlatString;
	else if(Switch == 6)
		return Default.TooFarToRepairString;
	else if(Switch == 7)
		return Default.NoAmmoToRepairString;
	else if(Switch == 8)
		return Default.NoAmmoToUpgradeString;
	else if(Switch == 9)
		return Default.ToFarToUpgradeString;

	return "If you can read this, it's a bug. Please squash it.";
}

defaultproperties
{
     NoDMRepairString="Sentinels cannot be repaired or sabotaged in DM."
     LimitReachedString="You cannot have any more Sentinels active at once."
     InsufficientAmmoString="Not enough ammo to deploy."
     NoRoomString="Not enough space to deploy here."
     TooFarString="Ceiling is too far away to deploy on."
     NotFlatString="Ceiling is not flat enough to deploy on."
     TooFarToRepairString="No Sentinel here to repair or sabotage."
     NoAmmoToRepairString="No ammo to repair with."
     NoAmmoToUpgradeString="Not enough ammo for that upgrade."
     ToFarToUpgradeString="Sentinel is too far away to upgrade."
     bIsUnique=True
     bFadeMessage=True
     Lifetime=2
     DrawColor=(B=0,G=0)
     StackMode=SM_Down
     PosY=0.800000
     FontSize=1
}
