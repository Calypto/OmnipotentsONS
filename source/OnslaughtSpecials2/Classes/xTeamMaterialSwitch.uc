/******************************************************************************
xTeamMaterialSwitch

Creation date: 2010-07-07 10:30
Last change: $Id$
Copyright © 2010, Wormbo
Website: http://www.koehler-homepage.de/Wormbo/
Feel free to reuse this code. Send me a note if you found it helpful or want
to report bugs/provide improvements.
Please ask for permission first, if you intend to make money off reused code.
******************************************************************************/

class xTeamMaterialSwitch extends xTeamBanner hidecategories(xTeamBanner);


//=============================================================================
// Properties
//=============================================================================

/** A MaterialSwitch with 4 materials: red, blue, neutral and disabled */
var() editconst editinline export MaterialSwitch MaterialSwitch; // editinline+export = create copy of subobject

/**
Combiners to apply the team symbols to.
The symbol material is applied to Material2.
*/
var() Combiner TeamSymbolCombiners[2];


simulated function PostBeginPlay()
{
	Super(Decoration).PostBeginPlay();
}


simulated function UpdateForTeam()
{
	MaterialSwitch.Current = Min(Team, MaterialSwitch.Materials.Length - 1);
	MaterialSwitch.Material = MaterialSwitch.Materials[MaterialSwitch.Current];
	
	if (GRI != None && Team < 2 && GRI.TeamSymbols[Team] != None && TeamSymbolCombiners[Team] != None)
		TeamSymbolCombiners[Team].Material2 = GRI.TeamSymbols[Team];
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     Begin Object Class=ConstantColor Name=RedTeamColor
         Color=(R=255,A=255)
     End Object

     Begin Object Class=ConstantColor Name=BlueTeamColor
         Color=(B=255,G=64,R=32,A=255)
     End Object

     Begin Object Class=ConstantColor Name=NeutralColor
         Color=(B=192,G=192,R=192,A=255)
     End Object

     Begin Object Class=ConstantColor Name=DisabledColor
         Color=(B=64,G=64,R=64,A=255)
     End Object

     Begin Object Class=MaterialSwitch Name=TeamSwitch
         Materials(0)=ConstantColor'OnslaughtSpecials2.xTeamMaterialSwitch.RedTeamColor'
         Materials(1)=ConstantColor'OnslaughtSpecials2.xTeamMaterialSwitch.BlueTeamColor'
         Materials(2)=ConstantColor'OnslaughtSpecials2.xTeamMaterialSwitch.NeutralColor'
         Materials(3)=ConstantColor'OnslaughtSpecials2.xTeamMaterialSwitch.DisabledColor'
     End Object
     MaterialSwitch=MaterialSwitch'OnslaughtSpecials2.xTeamMaterialSwitch.TeamSwitch'

     DrawType=DT_Sprite
     bHidden=True
     Mesh=None
     Texture=Texture'Engine.S_MaterialTrigger'
     bCollideActors=False
}
