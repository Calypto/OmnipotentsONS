//=============================================================================
// OnsCRestore -- puts the stock Onslaught messages back when the client leaves the map.
// ONSOnslaughtMessage reads its strings from class defaults, and class defaults outlive a map
// change, so without this the Christmas messages would carry over to the next server or map.
//=============================================================================
class OnsCRestore extends Interaction;

// Re-reads the stock strings from Onslaught.int (in the current language).
static final function RestoreONSMessages()
{
	local class<ONSOnslaughtMessage> M;

	M = class'ONSOnslaughtMessage';
	M.default.RedTeamPowerCoreString = Localize("ONSOnslaughtMessage", "RedTeamPowerCoreString", "Onslaught");
	M.default.BlueTeamPowerCoreString = Localize("ONSOnslaughtMessage", "BlueTeamPowerCoreString", "Onslaught");
	M.default.InvincibleCoreString = Localize("ONSOnslaughtMessage", "InvincibleCoreString", "Onslaught");
	M.default.UnattainableNodeString = Localize("ONSOnslaughtMessage", "UnattainableNodeString", "Onslaught");
	M.default.RedPowerCoreAttackedString = Localize("ONSOnslaughtMessage", "RedPowerCoreAttackedString", "Onslaught");
	M.default.BluePowerCoreAttackedString = Localize("ONSOnslaughtMessage", "BluePowerCoreAttackedString", "Onslaught");
	M.default.RedPowerNodeAttackedString = Localize("ONSOnslaughtMessage", "RedPowerNodeAttackedString", "Onslaught");
	M.default.BluePowerNodeAttackedString = Localize("ONSOnslaughtMessage", "BluePowerNodeAttackedString", "Onslaught");
	M.default.RedPowerCoreDestroyedString = Localize("ONSOnslaughtMessage", "RedPowerCoreDestroyedString", "Onslaught");
	M.default.BluePowerCoreDestroyedString = Localize("ONSOnslaughtMessage", "BluePowerCoreDestroyedString", "Onslaught");
	M.default.RedPowerNodeDestroyedString = Localize("ONSOnslaughtMessage", "RedPowerNodeDestroyedString", "Onslaught");
	M.default.BluePowerNodeDestroyedString = Localize("ONSOnslaughtMessage", "BluePowerNodeDestroyedString", "Onslaught");
	M.default.RedPowerCoreCriticalString = Localize("ONSOnslaughtMessage", "RedPowerCoreCriticalString", "Onslaught");
	M.default.BluePowerCoreCriticalString = Localize("ONSOnslaughtMessage", "BluePowerCoreCriticalString", "Onslaught");
	M.default.PressUseToTeleportString = Localize("ONSOnslaughtMessage", "PressUseToTeleportString", "Onslaught");
	M.default.RedPowerCoreVulnerableString = Localize("ONSOnslaughtMessage", "RedPowerCoreVulnerableString", "Onslaught");
	M.default.BluePowerCoreVulnerableString = Localize("ONSOnslaughtMessage", "BluePowerCoreVulnerableString", "Onslaught");
	M.default.RedPowerNodeUnderConstructionString = Localize("ONSOnslaughtMessage", "RedPowerNodeUnderConstructionString", "Onslaught");
	M.default.BluePowerNodeUnderConstructionString = Localize("ONSOnslaughtMessage", "BluePowerNodeUnderConstructionString", "Onslaught");
	M.default.RedPowerCoreDamagedString = Localize("ONSOnslaughtMessage", "RedPowerCoreDamagedString", "Onslaught");
	M.default.BluePowerCoreDamagedString = Localize("ONSOnslaughtMessage", "BluePowerCoreDamagedString", "Onslaught");
	M.default.RedPowerNodeSeveredString = Localize("ONSOnslaughtMessage", "RedPowerNodeSeveredString", "Onslaught");
	M.default.BluePowerNodeSeveredString = Localize("ONSOnslaughtMessage", "BluePowerNodeSeveredString", "Onslaught");
	M.default.PowerCoresAreDrainingString = Localize("ONSOnslaughtMessage", "PowerCoresAreDrainingString", "Onslaught");
	M.default.UnhealablePowerCoreString = Localize("ONSOnslaughtMessage", "UnhealablePowerCoreString", "Onslaught");
}

// Adds one restorer to the local player (once per map; it removes itself on the level change).
static final function Install(PlayerController PC)
{
	local int i;

	if ( ( PC == None ) || ( PC.Player == None ) || ( PC.Player.InteractionMaster == None ) )
		return;
	for ( i = 0; i < PC.Player.LocalInteractions.Length; i++ )
		if ( OnsCRestore(PC.Player.LocalInteractions[i]) != None )
			return;
	PC.Player.InteractionMaster.AddInteraction("OnsChristmasOmni.OnsCRestore", PC.Player);
}

event NotifyLevelChange()
{
	RestoreONSMessages();
	Master.RemoveInteraction(self);
}

defaultproperties
{
     bActive=False
}
