//=============================================================================
// SentinelTelemeter - Allows the Deployer to access target information.
// http://come.to/MrEvil
//=============================================================================
class baSentinelTelemeter extends baSentinelUpgrade;

defaultproperties
{
     AmmoCost=20
     UpgradeName="Telemeter"
     Description="Transmits current targeting information to allied Deployers. The Deployer displays received target locations on the HUD, greatly aiding tactical decision making.||The Deployer is cabable of processing telemetry from up to five Sentinels simultaneously. If more than five Sentinels are transmitting, then the Deployer will display information on only the five closest targets."
     ActivateSound=SoundGroup'WeaponSounds.ShieldGun.ShieldNoise'
}
