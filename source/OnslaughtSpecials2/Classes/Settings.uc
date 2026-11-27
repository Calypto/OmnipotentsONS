/******************************************************************************
Settings

Creation date: 2010-08-19 09:13
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class Settings extends Object config(User) perobjectconfig;


//=============================================================================
// Configuration
//=============================================================================

/** Whether to draw power node/core names. */
var config bool bShowNodeNames;

/** Whether to draw power node/core names. */
var config bool bOnlyShowVisibleNodes;


/**
Ensure the .ini entry exists.
*/
event Created()
{
	SaveConfig();
}


/**
Returns the settings object.
*/
static function Settings GetSettings()
{
	return new(None, "OnslaughtSpecials") default.Class;
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     bShowNodeNames=True
}
