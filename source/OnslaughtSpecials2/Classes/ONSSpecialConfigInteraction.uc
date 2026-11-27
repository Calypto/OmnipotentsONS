/******************************************************************************
ONSSpecialConfigInteraction

Creation date: 2010-08-07 10:34
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialConfigInteraction extends Interaction;


//=============================================================================
// Localization
//=============================================================================

var localized string BeaconToggleInfoString;
var localized string ShowAllNodeNames, ShowVisibleNodeNames, HideAllNodeNames;


//=============================================================================
// Variables
//=============================================================================

var Settings Settings;


static function EnsureInstanceExists(PlayerController PC)
{
	local int i;

	if (PC == None || Viewport(PC.Player) == None)
		return;

	for (i = 0; i < PC.Player.LocalInteractions.Length; ++i) {
		if (ONSSpecialConfigInteraction(PC.Player.LocalInteractions[i]) != None)
			return;
	}

	PC.Player.InteractionMaster.AddInteraction(string(default.Class), PC.Player);
}


event Initialized()
{
	Settings = class'Settings'.static.GetSettings();
	ViewportOwner.Actor.MyHud.AddTextMessage(Repl(BeaconToggleInfoString, "%c", class'GameInfo'.static.GetKeyBindName("ShowNodeBeacons", ViewportOwner.Actor)), class'ActionMessage', None);
}

event NotifyLevelChange()
{
	if (Master != None)
		Master.RemoveInteraction(Self);
}


exec function ShowNodeBeacons(string NewEnabled)
{
	if (NewEnabled == "") {
		if (Settings.bShowNodeNames && !Settings.bOnlyShowVisibleNodes) {
			Settings.bOnlyShowVisibleNodes = True;
			ViewportOwner.Actor.MyHud.Message(None, ShowVisibleNodeNames, '');
		}
		else {
			Settings.bOnlyShowVisibleNodes = False;
			Settings.bShowNodeNames = !Settings.bShowNodeNames;
			ViewportOwner.Actor.MyHud.Message(None, Eval(Settings.bShowNodeNames, ShowAllNodeNames, HideAllNodeNames), '');
		}
	}
	else {
		Settings.bOnlyShowVisibleNodes = False;
		Settings.bShowNodeNames = bool(NewEnabled);
		ViewportOwner.Actor.MyHud.Message(None, Eval(Settings.bShowNodeNames, ShowAllNodeNames, HideAllNodeNames), '');
	}
	Settings.SaveConfig();
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     BeaconToggleInfoString="Use [%c] to turn node/core beacons on or off."
     ShowAllNodeNames="Displaying all node names."
     ShowVisibleNodeNames="Displaying only visible node names."
     HideAllNodeNames="Hiding all node names."
     bActive=False
}
