/******************************************************************************
ONSSpecialPowerLinkDesigner

Creation date: 2010-08-19 13:24
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialPowerLinkDesigner extends LargeWindow dependson(ONSPowerlinkCustomSetupSupplement);


var automated moComboBox LinkSetupName;
var automated GUIButton SaveCustomSetup, DeleteCustomSetup, NewSetup, ExportOfficialSetup;
var automated GUIImage MapImage;

var array<ONSOnslaughtGame.PowerLinkSetup> LinkSetup;



function ExportOfficialLinkSetup(string SetupName)
{
	local string ExportString;
	local string CRLF, Indent;
	local int i, j, SetupNum;
	local float LocX, LocY;

	CRLF = Chr(13) $ Chr(10);
	Indent = "    ";
	SetupNum = Rand(100);
	LocX = Rand(17) * 16 - 128;
	LocY = Rand(17) * 16 - 128;

	ExportString = "Begin Map" $ CRLF;
	ExportString $= "Begin Actor Class=ONSPowerLinkOfficialSetup Name=ONSPowerLinkOfficialSetup"$SetupNum $ CRLF;
	ExportString $= Indent $ "SetupName=\""$SetupName$"\"" $ CRLF;
	for (i = 0; i < LinkSetup.Length; ++i) {
		ExportString $= Indent $ "LinkSetups("$i$")=(BaseNode=" $ LinkSetup[i].BaseNode $ ",LinkedNodes=(";
		for (j = 0; j < LinkSetup[i].LinkedNodes.Length; ++j) {
			if (j > 0)
				ExportString $= ",";
			ExportString $= LinkSetup[i].LinkedNodes[j];
		}
		ExportString $= ")" $ CRLF;
	}
	ExportString $= Indent $ "Location=(X="$LocX$",Y="$LocY$")";
	ExportString $= "End Actor" $ CRLF;
	ExportString $= "Begin Actor Class=ONSPowerlinkOfficialSetupSupplement Name=ONSPowerlinkOfficialSetupSupplement"$SetupNum $ CRLF;
	ExportString $= Indent $ "SetupName=\""$SetupName$"\"" $ CRLF;
	//for (i = 0; i < LinkSetup.Length; ++i) {
	//	ExportString $= Indent $ "LinkSetups=(BaseNode=" $ LinkSetup[i].BaseNode $ ",LinkedNodes=(";
	//	for (j = 0; j < LinkSetup[i].LinkedNodes.Length; ++j) {
	//		if (j > 0)
	//			ExportString $= ",";
	//		ExportString $= LinkSetup[i].LinkedNodes[j];
	//	}
	//	ExportString $= ")" $ CRLF;
	//}
	ExportString $= Indent $ "Location=(X="$LocX+8$",Y="$LocY+8$",Z=8.00)";
	ExportString $= "End Actor" $ CRLF;
	ExportString $= "Begin Surface" $ CRLF;
	ExportString $= "End Surface" $ CRLF;
	ExportString $= "End Map" $ CRLF;
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
}
