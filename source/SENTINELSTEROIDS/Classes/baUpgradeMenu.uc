//=============================================================================
// baupgrademenu
// http://come.to/MrEvil
//=============================================================================
class baupgrademenu extends GUIPage;

var GUIScrollTextBox UpgradeDescriptionBox;
var GUIListBox UpgradeListBox, AppliedUpgradesListBox;

var class<baSentinelUpgrade> ChosenUpgrade;

var baSentinel SentinelToUpgrade;

function InitComponent(GUIController MyController, GUIComponent MyOwner)
{
	Super.InitComponent(MyController, MyOwner);

	UpgradeDescriptionBox = GUIScrollTextBox(Controls[3]);
	UpgradeListBox = GUIListBox(Controls[4]);
	AppliedUpgradesListBox = GUIListBox(Controls[5]);
	AppliedUpgradesListBox.List.bAcceptsInput = false;
	AppliedUpgradesListBox.List.bCaptureMouse = false;
	AppliedUpgradesListBox.List.bNeverFocus = true;

	SetTimer(0.1, false);
}

function Timer()
{
	SentinelToUpgrade = SentinelInRange();

	if(SentinelToUpgrade == None)
	{
		Controller.CloseMenu();
		return;
	}

	PopulateUpgradeList();
}

function PopulateUpgradeList()
{
	local int i;
	local baSentinelUpgrade U;
	local baSentinelDeployer SD;

	if(SentinelToUpgrade.Upgrade != None)
	{
		for(U = SentinelToUpgrade.Upgrade; U != None; U = U.NextUpgrade)
			AppliedUpgradesListBox.List.Add(U.UpgradeName);

		AppliedUpgradesListBox.List.SetIndex(-1);
	}

	if(PlayerOwner().PlayerReplicationInfo.Team == None)
	{
		UpgradeDescriptionBox.SetContent("No upgrading in non-team games.");
		return;
	}

	SD = baSentinelDeployer(PlayerOwner().Pawn.Weapon);

	if(SD == None || !SD.bAllowUpgrades)
	{
		UpgradeDescriptionBox.SetContent("Upgrades disabled.");
		return;
	}

	if(SD.UpgradeClasses.Length > 0)
	{
		for(i = 0; i < SD.UpgradeClasses.Length; i++)
		{
			if(SentinelToUpgrade.AllowUpgrade(SD.UpgradeClasses[i]))
				UpgradeListBox.List.Add(SD.UpgradeClasses[i].Default.UpgradeName, SD.UpgradeClasses[i], SD.Descriptions[i]);
		}
	}
	//else
	//	log("No upgrades that can be applied to this Sentinel.");

	UpgradeListBox.List.SetIndex(-1);
	UpgradeDescriptionBox.SetContent("No upgrade selected.");
}

function InternalOnChange(GUIComponent Sender)
{
	local string Desc;

	if(Sender == UpgradeListBox)
	{
		ChosenUpgrade = class<baSentinelUpgrade>(UpgradeListBox.List.GetObjectAtIndex(UpgradeListBox.List.Index));

		if(ChosenUpgrade == None)
			return;

		Desc = UpgradeListBox.List.GetItemAtIndex(UpgradeListBox.List.Index);
		Desc = Desc$"||"$"Cost:";
		Desc = Desc@ChosenUpgrade.Default.AmmoCost;
		Desc = Desc$"||"$UpgradeListBox.List.GetExtraAtIndex(UpgradeListBox.List.Index);
		UpgradeDescriptionBox.SetContent(Desc);
	}
}

function bool InternalOnClick(GUIComponent Sender)
{
	if(Sender==Controls[1]) //Cancel
		Controller.CloseMenu();
	else if(Sender==Controls[2]) //Upgrade
	{
		if(ChosenUpgrade != None)
			baSentinelDeployer(PlayerOwner().Pawn.Weapon).DoUpgrade(ChosenUpgrade);

		Controller.CloseMenu();
	}
	else if(Sender==Controls[0]) //Destroy
	{
		if(SentinelToUpgrade != None)
			baSentinelDeployer(PlayerOwner().Pawn.Weapon).DoRemove(SentinelToUpgrade);

		Controller.CloseMenu();
	}

	return true;
}

//Check if a potentially upgradeable Sentinel is in front of the player.
function baSentinel SentinelInRange()
{
	local PlayerController P;

	P = Playerowner();

	if(P.Pawn == None || P.Pawn.Weapon == None || !P.Pawn.Weapon.IsA('baSentinelDeployer'))
		return None;

	return baSentinelDeployer(P.Pawn.Weapon).SentinelInRange(class'baSentinelDeployerFire'.Default.UpgradeRange, True);
}

function InternalOnClose(optional Bool bCanceled)
{
	Super.OnClose(bCanceled);

	PlayerOwner().bFire = 0;
	PlayerOwner().bAltFire = 0;
}

defaultproperties
{
     bRenderWorld=True
     bAllowedAsLast=True
     OnClose=baUpgradeMenu.InternalOnClose
     Begin Object Class=GUIButton Name=DestroyButton
         Caption="Destroy"
         WinTop=0.760000
         WinLeft=0.230000
         WinWidth=0.200000
         OnClick=baUpgradeMenu.InternalOnClick
         OnKeyEvent=DestroyButton.InternalOnKeyEvent
     End Object
     Controls(0)=GUIButton'SENTINELSTEROIDS.baUpgradeMenu.DestroyButton'

     Begin Object Class=GUIButton Name=CancelButton
         Caption="Cancel"
         WinTop=0.100000
         WinLeft=0.470000
         WinWidth=0.200000
         OnClick=baUpgradeMenu.InternalOnClick
         OnKeyEvent=CancelButton.InternalOnKeyEvent
     End Object
     Controls(1)=GUIButton'SENTINELSTEROIDS.baUpgradeMenu.CancelButton'

     Begin Object Class=GUIButton Name=UpgradeButton
         Caption="Upgrade"
         WinTop=0.100000
         WinLeft=0.230000
         WinWidth=0.200000
         OnClick=baUpgradeMenu.InternalOnClick
         OnKeyEvent=UpgradeButton.InternalOnKeyEvent
     End Object
     Controls(2)=GUIButton'SENTINELSTEROIDS.baUpgradeMenu.UpgradeButton'

     Begin Object Class=GUIScrollTextBox Name=UpgradeDescription
         CharDelay=0.001500
         EOLDelay=0.250000
         OnCreateComponent=UpgradeDescription.InternalOnCreateComponent
         StyleName="SquareButton"
         WinTop=0.100000
         WinLeft=0.700000
         WinWidth=0.300000
         WinHeight=0.700000
         bAcceptsInput=False
         bNeverFocus=True
     End Object
     Controls(3)=GUIScrollTextBox'SENTINELSTEROIDS.baUpgradeMenu.UpgradeDescription'

     Begin Object Class=GUIListBox Name=UpgradeList
         bVisibleWhenEmpty=True
         OnCreateComponent=UpgradeList.InternalOnCreateComponent
         StyleName="SquareButton"
         WinTop=0.150000
         WinWidth=0.200000
         WinHeight=0.350000
         OnChange=baUpgradeMenu.InternalOnChange
     End Object
     Controls(4)=GUIListBox'SENTINELSTEROIDS.baUpgradeMenu.UpgradeList'

     Begin Object Class=GUIListBox Name=AppliedUpgradesList
         bVisibleWhenEmpty=True
         OnCreateComponent=AppliedUpgradesList.InternalOnCreateComponent
         StyleName="SquareButton"
         WinTop=0.550000
         WinWidth=0.200000
         WinHeight=0.250000
         bAcceptsInput=False
         bNeverFocus=True
         OnChange=baUpgradeMenu.InternalOnChange
     End Object
     Controls(5)=GUIListBox'SENTINELSTEROIDS.baUpgradeMenu.AppliedUpgradesList'

     Begin Object Class=GUILabel Name=AvailableText
         Caption="Available upgrades:"
         TextAlign=TXTA_Center
         TextColor=(B=0,G=180,R=220)
         TextFont="UT2SmallHeaderFont"
         WinTop=0.100000
         WinWidth=0.200000
         WinHeight=47.000000
     End Object
     Controls(6)=GUILabel'SENTINELSTEROIDS.baUpgradeMenu.AvailableText'

     Begin Object Class=GUILabel Name=AppliedText
         Caption="Applied upgrades:"
         TextAlign=TXTA_Center
         TextColor=(B=0,G=180,R=220)
         TextFont="UT2SmallHeaderFont"
         WinTop=0.500000
         WinWidth=0.200000
         WinHeight=47.000000
     End Object
     Controls(7)=GUILabel'SENTINELSTEROIDS.baUpgradeMenu.AppliedText'

}
