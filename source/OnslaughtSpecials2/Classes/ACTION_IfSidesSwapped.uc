/******************************************************************************
Enters the following section only if sides are switched on an Onslaught map.

Creation date: 2010-08-08 15:12
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ACTION_IfSidesSwapped extends ScriptedAction;


var() bool bSidesSwitched;


function ProceedToNextAction(ScriptedController C)
{
	C.ActionNum += 1;
	if (ONSOnslaughtGame(C.Level.Game) == None || ONSOnslaughtGame(C.Level.Game).bSidesAreSwitched != bSidesSwitched)
		ProceedToSectionEnd(C);
}


function bool StartsSection()
{
	return true;
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     bSidesSwitched=True
     ActionString="If sides are switched"
}
