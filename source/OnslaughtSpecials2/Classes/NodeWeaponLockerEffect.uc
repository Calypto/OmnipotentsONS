/******************************************************************************
NodeWeaponLockerEffect

Creation date: 2010-07-10 20:09
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class NodeWeaponLockerEffect extends FX_WeaponLocker;


var bool bDisabled;
var color TeamColorsFlare[3], TeamColorsCircle[3];


function TurnOff(float Delay)
{
	bHidden = true;
	if (Delay == 0)
		bDisabled = True;
	else
		SetTimer(Delay, false);
}


function TurnOn()
{
	bDisabled = False;
	bHidden = False;
}


function SetTeam(byte TeamNum)
{
	Emitters[0].ColorScale[1].Color = TeamColorsFlare[Min(TeamNum, ArrayCount(TeamColorsFlare) - 1)];
	Emitters[1].ColorScale[1].Color = TeamColorsCircle[Min(TeamNum, ArrayCount(TeamColorsCircle) - 1)];
}


function NotifyLocalPlayerDead(PlayerController PC)
{
	if (!bDisabled)
		bHidden = False;
}


function Timer()
{
	if (!bDisabled)
		bHidden = False;
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     TeamColorsFlare(0)=(B=64,G=96,R=255)
     TeamColorsFlare(1)=(B=255,G=128,R=64)
     TeamColorsFlare(2)=(B=64,G=255,R=128)
     TeamColorsCircle(0)=(B=96,G=128,R=255)
     TeamColorsCircle(1)=(B=255,G=128,R=96)
     TeamColorsCircle(2)=(B=128,G=255,R=192)
}
