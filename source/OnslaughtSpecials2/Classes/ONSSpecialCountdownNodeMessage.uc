/******************************************************************************
ONSSpecialCountdownNodeMessage

Creation date: 2010-08-08 11:47
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialCountdownNodeMessage extends CriticalEventPlus dependson(ONSPowerNodeSpecial);


static simulated function ClientReceive(PlayerController P, optional int MessageSwitch, optional PlayerReplicationInfo RelatedPRI_1, optional PlayerReplicationInfo RelatedPRI_2, optional Object OptionalObject)
{
	local ONSPowerNodeSpecial.TAnnouncement Announcement;

	Super.ClientReceive(P, MessageSwitch, RelatedPRI_1, RelatedPRI_2, OptionalObject);

	Announcement = GetAnnouncement(MessageSwitch, ONSPowerNodeSpecial(OptionalObject));
	if (Announcement.AnnouncementSound != None)
		P.PlayAnnouncement(Announcement.AnnouncementSound, 2, true);
	else if (Announcement.AnnouncementName != '')
		P.PlayStatusAnnouncement(Announcement.AnnouncementName, 2, true);

}

static function string GetString(optional int MessageSwitch, optional PlayerReplicationInfo RelatedPRI_1, optional PlayerReplicationInfo RelatedPRI_2, optional Object OptionalObject)
{
	local ONSPowerNodeSpecial.TAnnouncement Announcement;

	Announcement = GetAnnouncement(MessageSwitch, ONSPowerNodeSpecial(OptionalObject));
	return Announcement.AnnouncementText;
}


static function ONSPowerNodeSpecial.TAnnouncement GetAnnouncement(int MessageSwitch, ONSPowerNodeSpecial Node)
{
	local ONSPowerNodeSpecial.TAnnouncement Announcement;
	local int TeamIndex;
	local array<ONSPowerNodeSpecial.TAnnouncement> AnnouncementList;

	if (Node != None) {
		TeamIndex = MessageSwitch % 10;
		MessageSwitch /= 10;

		switch (MessageSwitch) {
		case 0:
			AnnouncementList = Node.BuiltAnnouncements;
			break;
		case 1:
			AnnouncementList = Node.HalfTimeAnnouncements;
			break;
		case 2:
			AnnouncementList = Node.TenSecondsLeftAnnouncements;
			break;
		case 3:
			AnnouncementList = Node.SuccessAnnouncements;
			break;
		case 4:
			AnnouncementList = Node.DestroyedAnnouncements;
			break;
		default:
			warn("Invalid MessageSwitch" @ MessageSwitch);
		}

		if (AnnouncementList.length == 1)
			return AnnouncementList[0];
		else if (TeamIndex < AnnouncementList.length)
			return AnnouncementList[TeamIndex];
	}
	return Announcement;
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     bIsUnique=False
     bIsPartiallyUnique=True
     Lifetime=2
     StackMode=SM_Down
     PosY=0.100000
}
