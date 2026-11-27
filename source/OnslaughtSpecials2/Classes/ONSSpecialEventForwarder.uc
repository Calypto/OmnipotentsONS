/******************************************************************************
Forwards a trigger/untrigger event to its owner.

Creation date: 2010-06-11 00:39
Last change: $Id$
Copyright © 2010, Wormbo
Website: http://www.koehler-homepage.de/Wormbo/
Feel free to reuse this code. Send me a note if you found it helpful or want
to report bugs/provide improvements.
Please ask for permission first, if you intend to make money off reused code.
******************************************************************************/

class ONSSpecialEventForwarder extends Info;


function Trigger(Actor Origin, Pawn Causer)
{
	//log(Self@"Trigger"@Owner@Origin@Causer);
	if (Owner != None)
		Owner.Trigger(Origin, Causer);
	else
		Destroy();
}
function UnTrigger(Actor Origin, Pawn Causer)
{
	//log(Self@"Untrigger"@Owner@Origin@Causer);
	if (Owner != None)
		Owner.UnTrigger(Origin, Causer);
	else
		Destroy();
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
}
