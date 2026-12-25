//=============================================================================
// OnsCAnnouncer -- limits how often the long Grinch "node under construction" and "node destroyed"
// clips play.
// Stands in for the local player's StatusAnnouncer (client side, see OnsCCatcher). Every request
// goes to the player's own announcer, except that a limited clip plays at most once per interval.
// In between, the player's own announcer says its normal line.
// CacheExempt keeps this class out of the announcer list in the audio settings.
//=============================================================================
class OnsCAnnouncer extends AnnouncerVoice
	CacheExempt;

var AnnouncerVoice Inner;		// the player's own announcer

// By team: 0 = red, 1 = blue. None: not limited here, Inner answers. Set by OnsCCatcher.
var Sound ConstructionClip[2], DestroyedClip[2];
// Real seconds. Red and blue share a limit; construction and destroyed don't.
var float ConstructionInterval, DestroyedInterval;
var float NextConstructionTime, NextDestroyedTime;

// Returns the new stand-in for the caller to set up, or None if there is nothing to do.
static final function OnsCAnnouncer Install(PlayerController PC)
{
	local AnnouncerVoice AV;
	local OnsCAnnouncer A;

	if ( PC == None )
		return None;
	AV = PC.StatusAnnouncer;
	if ( ( AV == None ) || ( OnsCAnnouncer(AV) != None ) )
		return None;
	A = PC.Spawn(class'OnsCAnnouncer');
	if ( A == None )
		return None;

	A.Inner = AV;
	// For code that reads these directly.
	A.AnnouncerName = AV.AnnouncerName;
	A.SoundPackage = AV.SoundPackage;
	A.FallbackSoundPackage = AV.FallbackSoundPackage;
	A.AlternateFallbackSoundPackage = AV.AlternateFallbackSoundPackage;
	PC.StatusAnnouncer = A;
	return A;
}

// Only called when an announcement is about to play.
function sound GetSound(name AName)
{
	local Sound Clip;

	if ( Level.TimeSeconds >= NextConstructionTime )
		{
		if ( AName == 'Red_powernode_under_construction' )
			Clip = ConstructionClip[0];
		else if ( AName == 'Blue_powernode_under_construction' )
			Clip = ConstructionClip[1];
		if ( Clip != None )
			{
			NextConstructionTime = Level.TimeSeconds + ConstructionInterval * Level.TimeDilation;
			return Clip;
			}
		}
	if ( Level.TimeSeconds >= NextDestroyedTime )
		{
		if ( AName == 'Red_powernode_destroyed' )
			Clip = DestroyedClip[0];
		else if ( AName == 'Blue_powernode_destroyed' )
			Clip = DestroyedClip[1];
		if ( Clip != None )
			{
			NextDestroyedTime = Level.TimeSeconds + DestroyedInterval * Level.TimeDilation;
			return Clip;
			}
		}
	return Inner.GetSound(AName);
}

function sound PrecacheSound(name AName)
{
	return Inner.PrecacheSound(AName);
}

function Sound PrecacheFallbackPackage( string Package, name AName )
{
	return Inner.PrecacheFallbackPackage(Package, AName);
}

function PrecacheAnnouncements( bool bRewardSounds )
{
	Inner.PrecacheAnnouncements(bRewardSounds);
}

defaultproperties
{
}
