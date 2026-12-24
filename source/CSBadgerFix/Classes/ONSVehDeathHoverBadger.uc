//=============================================================================
// ONSVehDeathHoverBadger.
// ONSVehDeathBadger is made for vehicles with their origin at the bottom of the hull.
//=============================================================================
class ONSVehDeathHoverBadger extends ONSVehDeathBadger;

simulated function PostBeginPlay()
{
	Super.PostBeginPlay();
	SetLocation(Location - (class'HoverBadgerOmni'.default.OriginOffset >> Rotation));
}

defaultproperties
{
}
