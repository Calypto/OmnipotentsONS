//=============================================================================
// SentinelCloak - Makes the Sentinel invisible whilst not firing.
// http://come.to/MrEvil
//=============================================================================
class baSentinelCloak extends baSentinelUpgrade;

var Material InvisMaterial;
var bool bInvisible;

replication
{
	reliable if(Role == ROLE_Authority)
		bInvisible;
}

function InitFor(baSentinel S)
{
	Super.InitFor(S);
	bInvisible = true;
	Invisible();
}

//Become visible again when firing.
function Fired()
{
	Super.Fired();
	bInvisible = false;
	Visible();
	SetTimer(1.0, false);
}

function Timer()
{
	bInvisible = true;
	Invisible();
}

//Make sure new weapons are invisible too.
function ChangedWeapon()
{
	Super.ChangedWeapon();
	bInvisible = true;
	Invisible();
}

simulated function Invisible()
{
	if(baSentinel == None)
		return;

	baSentinel.SetOverlayMaterial(InvisMaterial, 86400.0, true);
	baSentinel.Visibility = 1;

	if(baSentinel.SWeapon != None && baSentinel.SWeapon.WeaponAttachment != None)
		baSentinel.SWeapon.WeaponAttachment.SetOverlayMaterial(InvisMaterial, 86400.0, true);

	if(baSentinel.TeamMarker != None)
		baSentinel.TeamMarker.bHidden = true;
}

simulated function Visible()
{
	if(baSentinel == None)
		return;

	baSentinel.SetOverlayMaterial(None, 0.0, true);
	baSentinel.Visibility = baSentinel.Default.Visibility;

	if(baSentinel.SWeapon != None && baSentinel.SWeapon.WeaponAttachment != None)
		baSentinel.SWeapon.WeaponAttachment.SetOverlayMaterial(None, 0.0, true);

	if(baSentinel.TeamMarker != None)
		baSentinel.TeamMarker.bHidden = false;
}

simulated event PostNetReceive()
{
	if(bInvisible)
		Invisible();
	else
		Visible();
}

simulated function Destroyed()
{
	bInvisible = false;
	Visible();
	Super.Destroyed();
}

defaultproperties
{
     InvisMaterial=FinalBlend'XEffectMat.Combos.InvisOverlayFB'
     AmmoCost=100
     UpgradeName="Cloaking Device"
     Description="Designed for those who prefer cunning over raw power, the cloaking device consists of an intricate network of optic fibres, lenses and mirrors designed to route light from one side of the Sentinel to the other giving the appearance that it is not there at all.|| Because it interferes with the active scanning required for accurate targeting, the cloaking device is automatically disabled when the Sentinel needs to fire."
     ActivateSound=Sound'GameSounds.Combo.ComboActivated'
     bNetNotify=True
}
