//=============================================================================
// SentinelReplacerConfig - Config menu for the SentinelReplacer mutator.
// http://come.to/MrEvil
//=============================================================================
class baSentinelReplacerConfig extends GUIPage;

var moNumericEdit DMSentinelLimitBox, TeamSentinelLimitBox, InvasionSentinelLimitBox;
var moCheckBox ReplaceShieldBox, ReplaceSuperShieldBox, ReplaceSuperHealthBox;
var moNumericEdit HealthPercentBox, AdrenalinePercentBox;
var moCheckBox AllowUpgradesBox, bGOULBox, bBUZZGBox, bmonsterGBox;

function InitComponent(GUIController MyController, GUIComponent MyOwner)
{
	Super.InitComponent(MyController, MyOwner);

	DMSentinelLimitBox = moNumericEdit(Controls[4]);
	TeamSentinelLimitBox = moNumericEdit(Controls[5]);
	InvasionSentinelLimitBox = moNumericEdit(Controls[6]);
	DMSentinelLimitBox.SetValue(class'baomutSEntinelReplacer'.default.DMMaxCannons);
	TeamSentinelLimitBox.SetValue(class'baomutSEntinelReplacer'.default.TeamMaxCannons);
	InvasionSentinelLimitBox.SetValue(class'baomutSEntinelReplacer'.default.InvasionMaxCannons);

	ReplaceShieldBox = moCheckBox(Controls[8]);
	ReplaceSuperShieldBox = moCheckBox(Controls[9]);
	ReplaceSuperHealthBox = moCheckBox(Controls[10]);
	ReplaceShieldBox.Checked(class'baomutSEntinelReplacer'.default.bReplaceShield);
	ReplaceSuperShieldBox.Checked(class'baomutSEntinelReplacer'.default.bReplaceSuperShield);
	ReplaceSuperHealthBox.Checked(class'baomutSEntinelReplacer'.default.bReplaceSuperHealth);

	HealthPercentBox = moNumericEdit(Controls[12]);
	AdrenalinePercentBox = moNumericEdit(Controls[13]);
	HealthPercentBox.SetValue(class'baomutSEntinelReplacer'.default.HealthPercentReplaced);
	AdrenalinePercentBox.SetValue(class'baomutSEntinelReplacer'.default.AdrenalinePercentReplaced);

	AllowUpgradesBox = moCheckBox(Controls[16]);
	bGOULBox = moCheckBox(Controls[17]);
	bBUZZGBox = moCheckBox(Controls[18]);
	bmonsterGBox = moCheckBox(Controls[19]);
	AllowUpgradesBox.Checked(class'baomutSEntinelReplacer'.default.bAllowUpgrades);
	bGOULBox.Checked(class'baomutSEntinelReplacer'.default.bGOUL);
	bBUZZGBox.Checked(class'baomutSEntinelReplacer'.default.bBUZZG);
	bmonsterGBox.Checked(class'baomutSEntinelReplacer'.default.bmonsterG);

}

function bool InternalOnClick(GUIComponent Sender)
{
	class'baomutSEntinelReplacer'.default.DMMaxCannons = DMSentinelLimitBox.GetValue();
	class'baomutSEntinelReplacer'.default.TeamMaxCannons = TeamSentinelLimitBox.GetValue();
	class'baomutSEntinelReplacer'.default.InvasionMaxCannons = InvasionSentinelLimitBox.GetValue();

	class'baomutSEntinelReplacer'.default.bReplaceShield = ReplaceShieldBox.IsChecked();
	class'baomutSEntinelReplacer'.default.bReplaceSuperShield = ReplaceSuperShieldBox.IsChecked();
	class'baomutSEntinelReplacer'.default.bReplaceSuperHealth = ReplaceSuperHealthBox.IsChecked();

        class'baomutSEntinelReplacer'.default.bGOUL = bGOULBox.IsChecked();
	class'baomutSEntinelReplacer'.default.bBUZZG = bBUZZGBox.IsChecked();
	class'baomutSEntinelReplacer'.default.bmonsterG = bmonsterGBox.IsChecked();

	class'baomutSEntinelReplacer'.default.HealthPercentReplaced = HealthPercentBox.GetValue();
	class'baomutSEntinelReplacer'.default.AdrenalinePercentReplaced = AdrenalinePercentBox.GetValue();

	class'baomutSEntinelReplacer'.default.bAllowUpgrades = AllowUpgradesBox.IsChecked();

	class'baomutSEntinelReplacer'.static.StaticSaveConfig();

	Controller.CloseMenu(false);

	return true;
}

defaultproperties
{
     Begin Object Class=GUIButton Name=DialogBackground
         StyleName="ComboListBox"
         WinHeight=1.000000
         bBoundToParent=True
         bScaleToParent=True
         bAcceptsInput=False
         bNeverFocus=True
         OnKeyEvent=DialogBackground.InternalOnKeyEvent
     End Object
     Controls(0)=GUIButton'SENTINELSTEROIDS.baSentinelReplacerConfig.DialogBackground'

     Begin Object Class=GUIButton Name=OkButton
         Caption="OK"
         WinTop=0.730000
         WinLeft=0.590000
         WinWidth=0.200000
         OnClick=baSentinelReplacerConfig.InternalOnClick
         OnKeyEvent=OkButton.InternalOnKeyEvent
     End Object
     Controls(1)=GUIButton'SENTINELSTEROIDS.baSentinelReplacerConfig.OkButton'

     Begin Object Class=GUILabel Name=DialogText
         Caption="Sentinel Replacer Configuration"
         TextAlign=TXTA_Center
         TextColor=(B=0,G=130,R=220)
         TextFont="UT2HeaderFont"
         WinTop=0.220000
         WinHeight=32.000000
     End Object
     Controls(2)=GUILabel'SENTINELSTEROIDS.baSentinelReplacerConfig.DialogText'

     Begin Object Class=GUILabel Name=DialogText2
         Caption="Max. Sentinels per player:"
         TextColor=(B=0,G=180,R=220)
         WinTop=0.320000
         WinLeft=0.010000
         WinWidth=0.300000
         WinHeight=32.000000
     End Object
     Controls(3)=GUILabel'SENTINELSTEROIDS.baSentinelReplacerConfig.DialogText2'

     Begin Object Class=moNumericEdit Name=DMSentinelLimit
         MinValue=1
         MaxValue=999
         ComponentJustification=TXTA_Left
         CaptionWidth=0.650000
         Caption="DeathMatch"
         OnCreateComponent=DMSentinelLimit.InternalOnCreateComponent
         WinTop=0.380000
         WinLeft=0.010000
         WinWidth=0.230000
         WinHeight=0.050000
     End Object
     Controls(4)=moNumericEdit'SENTINELSTEROIDS.baSentinelReplacerConfig.DMSentinelLimit'

     Begin Object Class=moNumericEdit Name=TeamSentinelLimit
         MinValue=1
         MaxValue=999
         ComponentJustification=TXTA_Left
         CaptionWidth=0.650000
         Caption="Team games"
         OnCreateComponent=TeamSentinelLimit.InternalOnCreateComponent
         WinTop=0.440000
         WinLeft=0.010000
         WinWidth=0.230000
         WinHeight=0.050000
     End Object
     Controls(5)=moNumericEdit'SENTINELSTEROIDS.baSentinelReplacerConfig.TeamSentinelLimit'

     Begin Object Class=moNumericEdit Name=InvasionSentinelLimit
         MinValue=1
         MaxValue=999
         ComponentJustification=TXTA_Left
         CaptionWidth=0.650000
         Caption="Invasion"
         OnCreateComponent=InvasionSentinelLimit.InternalOnCreateComponent
         WinTop=0.500000
         WinLeft=0.010000
         WinWidth=0.230000
         WinHeight=0.050000
     End Object
     Controls(6)=moNumericEdit'SENTINELSTEROIDS.baSentinelReplacerConfig.InvasionSentinelLimit'

     Begin Object Class=GUILabel Name=DialogText3
         Caption="Large crates replace:"
         TextColor=(B=0,G=180,R=220)
         WinTop=0.380000
         WinLeft=0.350000
         WinWidth=0.300000
         WinHeight=32.000000
     End Object
     Controls(7)=GUILabel'SENTINELSTEROIDS.baSentinelReplacerConfig.DialogText3'

     Begin Object Class=moCheckBox Name=ReplaceShield
         ComponentJustification=TXTA_Left
         Caption="Replace baShield"
         OnCreateComponent=ReplaceShield.InternalOnCreateComponent
         WinTop=0.440000
         WinLeft=0.350000
         WinWidth=0.300000
         WinHeight=0.040000
     End Object
     Controls(8)=moCheckBox'SENTINELSTEROIDS.baSentinelReplacerConfig.ReplaceShield'

     Begin Object Class=moCheckBox Name=ReplaceSuperShield
         ComponentJustification=TXTA_Left
         Caption="Replace SuperShield"
         OnCreateComponent=ReplaceSuperShield.InternalOnCreateComponent
         WinTop=0.500000
         WinLeft=0.350000
         WinWidth=0.300000
         WinHeight=0.040000
     End Object
     Controls(9)=moCheckBox'SENTINELSTEROIDS.baSentinelReplacerConfig.ReplaceSuperShield'

     Begin Object Class=moCheckBox Name=ReplaceSuperHealth
         ComponentJustification=TXTA_Left
         Caption="Replace SuperHealth"
         OnCreateComponent=ReplaceSuperHealth.InternalOnCreateComponent
         WinTop=0.560000
         WinLeft=0.350000
         WinWidth=0.300000
         WinHeight=0.040000
     End Object
     Controls(10)=moCheckBox'SENTINELSTEROIDS.baSentinelReplacerConfig.ReplaceSuperHealth'

     Begin Object Class=GUILabel Name=DialogText4
         Caption="Small crates percent:"
         TextColor=(B=0,G=180,R=220)
         WinTop=0.380000
         WinLeft=0.760000
         WinWidth=0.300000
         WinHeight=32.000000
     End Object
     Controls(11)=GUILabel'SENTINELSTEROIDS.baSentinelReplacerConfig.DialogText4'

     Begin Object Class=moNumericEdit Name=HealthPercent
         MaxValue=100
         ComponentJustification=TXTA_Left
         CaptionWidth=0.650000
         Caption="Health vials"
         OnCreateComponent=HealthPercent.InternalOnCreateComponent
         WinTop=0.440000
         WinLeft=0.760000
         WinWidth=0.230000
         WinHeight=0.050000
     End Object
     Controls(12)=moNumericEdit'SENTINELSTEROIDS.baSentinelReplacerConfig.HealthPercent'

     Begin Object Class=moNumericEdit Name=AdrenalinePercent
         MaxValue=100
         ComponentJustification=TXTA_Left
         CaptionWidth=0.650000
         Caption="Adrenaline pills"
         OnCreateComponent=AdrenalinePercent.InternalOnCreateComponent
         WinTop=0.500000
         WinLeft=0.760000
         WinWidth=0.230000
         WinHeight=0.050000
     End Object
     Controls(13)=moNumericEdit'SENTINELSTEROIDS.baSentinelReplacerConfig.AdrenalinePercent'

     Begin Object Class=GUILabel Name=DialogText5
         Caption="Ammo replacement options:"
         TextAlign=TXTA_Center
         TextColor=(B=0,G=180,R=220)
         TextFont="UT2SmallHeaderFont"
         WinTop=0.320000
         WinLeft=0.500000
         WinWidth=0.300000
         WinHeight=32.000000
     End Object
     Controls(14)=GUILabel'SENTINELSTEROIDS.baSentinelReplacerConfig.DialogText5'

     Begin Object Class=GUILabel Name=DialogText6
         Caption="Miscellaneous options: upgrade| bonusweapons 1 , 2 , 3"
         TextColor=(B=0,G=180,R=220)
         WinTop=0.620000
         WinLeft=0.010000
         WinWidth=0.300000
         WinHeight=32.000000
     End Object
     Controls(15)=GUILabel'SENTINELSTEROIDS.baSentinelReplacerConfig.DialogText6'

     Begin Object Class=moCheckBox Name=AllowUpgrades
         ComponentJustification=TXTA_Left
         Caption="Allow upgrades"
         OnCreateComponent=AllowUpgrades.InternalOnCreateComponent
         WinTop=0.680000
         WinLeft=0.010000
         WinWidth=0.300000
         WinHeight=0.040000
     End Object
     Controls(16)=moCheckBox'SENTINELSTEROIDS.baSentinelReplacerConfig.AllowUpgrades'

     Begin Object Class=moCheckBox Name=bGOUL
         ComponentJustification=TXTA_Left
         Caption="GoulGun"
         OnCreateComponent=bGOUL.InternalOnCreateComponent
         WinTop=0.680000
         WinLeft=0.450000
         WinWidth=0.300000
         WinHeight=0.040000
     End Object
     Controls(17)=moCheckBox'SENTINELSTEROIDS.baSentinelReplacerConfig.bGOUL'

     Begin Object Class=moCheckBox Name=bBUZZG
         ComponentJustification=TXTA_Left
         Caption="Buzzsaw"
         OnCreateComponent=bBUZZG.InternalOnCreateComponent
         WinTop=0.680000
         WinLeft=0.550000
         WinWidth=0.300000
         WinHeight=0.040000
     End Object
     Controls(18)=moCheckBox'SENTINELSTEROIDS.baSentinelReplacerConfig.bBUZZG'

     Begin Object Class=moCheckBox Name=bMonsterG
         ComponentJustification=TXTA_Left
         Caption="Spawnergun"
         OnCreateComponent=bMonsterG.InternalOnCreateComponent
         WinTop=0.680000
         WinLeft=0.650000
         WinWidth=0.300000
         WinHeight=0.040000
     End Object
     Controls(19)=moCheckBox'SENTINELSTEROIDS.baSentinelReplacerConfig.bMonsterG'

     WinTop=0.200000
     WinHeight=0.600000
}
