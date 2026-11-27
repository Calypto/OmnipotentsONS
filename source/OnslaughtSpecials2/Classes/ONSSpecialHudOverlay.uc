/******************************************************************************
ONSSpecialHudOverlay

Creation date: 2010-07-04 12:22
Last change: $Id$
Copyright (c) 2010, Wormbo
******************************************************************************/

class ONSSpecialHudOverlay extends HudOverlay config(User);


//=============================================================================
// Properties
//=============================================================================

var Texture BeaconTexture;
var IntBox BeaconBGCoords;
var int BeaconBGBorder;
var FloatBox CrosshairArea;


//=============================================================================
// Variables
//=============================================================================

/** Entry point to the circular linked list of nodes and cores. */
var ONSPowerCore Node;

var transient vector CamLoc, CamDir;
var transient rotator CamRot;
var transient byte LocalTeam;
var transient Actor ViewTarget;
var ONSHUDOnslaught Hud;
var Settings Settings;


static function ONSSpecialHudOverlay GetInstance(Hud H)
{
	local ONSSpecialHudOverlay HudOverlay;
	local int i;

	if (H == None)
		return None;

	for (i = 0; i < H.Overlays.Length; ++i) {
		if (ONSSpecialHudOverlay(H.Overlays[i]) != None)
			return ONSSpecialHudOverlay(H.Overlays[i]);
	}

	HudOverlay = H.Spawn(default.Class);
	H.AddHudOverlay(HudOverlay);
	HudOverlay.Hud = ONSHUDOnslaught(H);
	if (HudOverlay.Hud != None)
		class'ONSSpecialConfigInteraction'.static.EnsureInstanceExists(H.Level.GetLocalPlayerController());
	return HudOverlay;
}


function PostBeginPlay()
{
	Settings = class'Settings'.static.GetSettings();
}


function Render(Canvas C)
{
	local ONSPowerCore CurrentNode;
	local ONSPowerNodeSpecial SpecialNode;
	local ONSPowerCoreSpecial SpecialCore;

	if (C.Viewport.GUIController.bActive || Hud == None)
		return;

	if (Hud.PlayerOwner == None || Hud.PawnOwner == None || Hud.PawnOwnerPRI == None || Hud.PlayerOwner.IsSpectating() && Hud.PlayerOwner.bBehindView) {
		if (Hud.PlayerOwner.PlayerReplicationInfo == None || !Hud.PlayerOwner.PlayerReplicationInfo.bOnlySpectator)
			return;
	}
	else if (Hud.PawnOwner.bHideRegularHUD)
		return;

	if (Level.bShowRadarMap && !Hud.bMapDisabled) {
		CurrentNode = Node;
		do {
			SpecialNode = ONSPowerNodeSpecial(CurrentNode);

			if (SpecialNode != None)
				SpecialNode.DrawRadarLabel(C, Hud);

			CurrentNode = CurrentNode.NextCore;
		} until (CurrentNode == Node || CurrentNode == None);
	}

	C.GetCameraLocation(CamLoc, CamRot);
	CamDir = vector(CamRot);
	LocalTeam = C.Viewport.Actor.GetTeamNum();
	ViewTarget = C.Viewport.Actor.ViewTarget;
	CurrentNode = Node;
	do {
		SpecialNode = ONSPowerNodeSpecial(CurrentNode);
		SpecialCore = ONSPowerCoreSpecial(CurrentNode);

		if (SpecialNode != None && SpecialNode.HasSpecialHealthBar() || SpecialCore != None && SpecialCore.HasSpecialHealthBar()) {
			DrawHealthBar(C, CurrentNode);
		}

		CurrentNode = CurrentNode.NextCore;
	} until (CurrentNode == Node || CurrentNode == None);
}


function vector GetHUDOffset(ONSPowerCore P, Canvas C)
{
	local vector Offset, ScreenLocation;

	if (ONSPowerNode(P) != None)
		Offset = ONSPowerNode(P).EnergySphere.Location + vect(0,0,1) * ONSPowerNode(P).EnergySphere.CollisionHeight - P.Location;
	else
		Offset = vect(0,0,1.1) * P.CollisionHeight;

	if (ViewTarget != None) {
		Offset.Z += 0.1 * VSize(ViewTarget.Location - P.Location);
	}

	if (ONSPowerNode(P) != None) {
		ScreenLocation = C.WorldToScreen(P.Location + Offset);
		if (ScreenLocation.Y < 0.12 * C.ClipY || Level.bShowRadarMap && !Hud.bMapDisabled && ScreenLocation.X > (Hud.RadarPosX - Hud.RadarScale * Hud.HudScale) * C.ClipX && ScreenLocation.X < Hud.RadarPosX * C.ClipX && ScreenLocation.Y > Hud.RadarPosY * C.ClipY && ScreenLocation.Y < Hud.RadarPosY * C.ClipY + Hud.RadarScale * Hud.HudScale * C.ClipX) {
			Offset = 0.5 * (ONSPowerNode(P).EnergySphere.Location - P.Location);
			ScreenLocation = C.WorldToScreen(P.Location + Offset);
			if (ScreenLocation.Y < 0.12 * C.ClipY || Level.bShowRadarMap && !Hud.bMapDisabled && ScreenLocation.X > (Hud.RadarPosX - Hud.RadarScale * Hud.HudScale) * C.ClipX && ScreenLocation.X < Hud.RadarPosX * C.ClipX && ScreenLocation.Y > Hud.RadarPosY * C.ClipY && ScreenLocation.Y < Hud.RadarPosY * C.ClipY + Hud.RadarScale * Hud.HudScale * C.ClipX)
				return vect(0,0,0);
		}
	}

	return Offset;
}


function float ScreenAreaFade(Canvas C, vector ScreenLocation, FloatBox FadeArea, float CutOffDist)
{
	local float CenterDist;

	if (ScreenLocation.X <= FadeArea.X1 * C.ClipX || ScreenLocation.X >= FadeArea.X2 * C.ClipX || ScreenLocation.Y <= FadeArea.Y1 * C.ClipY || ScreenLocation.Y >= FadeArea.Y2 * C.ClipY)
		return 1.0;

	CenterDist = FMax(2.0 * Abs(ScreenLocation.X / C.ClipX - 0.5 * (FadeArea.X1 + FadeArea.X2)) / Abs(FadeArea.X1 - FadeArea.X2), 2.0 * Abs(ScreenLocation.Y / C.ClipY - 0.5 * (FadeArea.Y1 + FadeArea.Y2)) / Abs(FadeArea.Y1 - FadeArea.Y2));
	return FMax((CenterDist - CutOffDist) / (1 - CutOffDist), 0.0);
}


function DrawHealthBar(Canvas C, ONSPowerCore P)
{
	local vector ScreenLocation, HudOffset;
	local float CounterXL, CounterYL;
	local float HealthXL, HealthMaxXL, HealthYL;
	local float TextXL, TextYL, OldModW, VisibilityModW, OverlapModW;
	local string NodeName, CountdownString;
	local bool bDrawHealth;
	local FloatBox MapArea;

	HudOffset = GetHUDOffset(P, C);
	if (CamDir dot (P.Location + HudOffset - CamLoc) < 0)
		return; // behind camera

	// check if on screen at all
	ScreenLocation = C.WorldToScreen(P.Location + HudOffset);
	ScreenLocation.X = Round(ScreenLocation.X);
	ScreenLocation.Y = Round(ScreenLocation.Y);
	if (ScreenLocation.X < 0 || ScreenLocation.X >= C.ClipX || ScreenLocation.Y < 0 || ScreenLocation.Y >= C.ClipY)
		return;

	// check if overlaps crosshair
	OverlapModW = ScreenAreaFade(C, ScreenLocation, CrosshairArea, 0.5);

	if (Level.bShowRadarMap && !Hud.bMapDisabled) {
		MapArea.X1 = (Hud.RadarPosX - 1.1 * Hud.RadarScale * Hud.HudScale);
		MapArea.X2 = (Hud.RadarPosX + 0.1 * Hud.RadarScale * Hud.HudScale);
		MapArea.Y1 = (Hud.RadarPosY * C.ClipY - 0.1 * Hud.RadarScale * Hud.HudScale * C.ClipX) / C.ClipY;
		MapArea.Y2 = (Hud.RadarPosY * C.ClipY + 1.1 * Hud.RadarScale * Hud.HudScale * C.ClipX) / C.ClipY;

		OverlapModW = FMin(OverlapModW, ScreenAreaFade(C, ScreenLocation, MapArea, 0.7));
	}

	// fade if not visible or far away
	if (CheckVisibility(P)) {
		VisibilityModW = FClamp(Hud.HealthBarViewDist / VSize(P.Location - CamLoc), 0.35, 0.9);

		if (VisibilityModW == 0.35 && (!P.PoweredBy(LocalTeam) || P.DefenderTeamIndex == LocalTeam && !P.PoweredBy(1 - LocalTeam)))
			return;

		bDrawHealth = P.CoreStage == 0 || P.CoreStage == 2; // was recently rendered, draw health if active or constructing
	}
	else {
		if (Settings.bOnlyShowVisibleNodes || !P.PoweredBy(LocalTeam) || P.DefenderTeamIndex == LocalTeam && !P.PoweredBy(1 - LocalTeam))
			return;

		VisibilityModW = 0.2;
	}

	// find node name
	if (P.ObjectiveName != "" && P.ObjectiveName != class'ONSPowerNode'.default.ObjectiveName)
		NodeName = P.ObjectiveName;
	else if (ONSPowerNode(P) == None)
		NodeName = P.GetHumanReadableName();
	else if (!bDrawHealth)
		NodeName = Trim(P.ObjectiveStringSuffix) @ P.NodeNum;

	if (ONSPowerNodeSpecial(P) != None)
		CountdownString = ONSPowerNodeSpecial(P).GetCountdownString();

	if (bDrawHealth)
		HealthYL = Hud.HealthBarHeight * FMax(C.ClipY / 768.0, 1.0);

	OldModW = C.ColorModulate.W;

	C.Style = ERenderStyle.STY_Alpha;
	if (Settings.bShowNodeNames) {
		C.Font = Hud.GetConsoleFont(C);
		C.StrLen(Eval(NodeName != "", NodeName, "Powernode"), TextXL, TextYL);
		HealthMaxXL = 0.9 * TextXL;
		if (CountdownString != "") {
			C.Font = Hud.GetMediumFontFor(C);
			C.StrLen(CountdownString, CounterXL, CounterYL);
		}

		if (OverlapModW > 0 && (NodeName != "" || CountdownString != "")) {
			C.ColorModulate.W = OldModW * VisibilityModW * OverlapModW;

			// draw beacon background
			if (P.DefenderTeamIndex < 2)
				C.DrawColor = Hud.HudColorTeam[P.DefenderTeamIndex];
			else
				C.DrawColor = Hud.HudColorNormal;

			DrawBackgroundWithBorder(C, ScreenLocation, FMax(float(bDrawHealth || NodeName != "") * TextXL, CounterXL), (float(bDrawHealth) + float(NodeName != "")) * TextYL + CounterYL, BeaconTexture, BeaconBGCoords, BeaconBGBorder, C.ClipY / 768.0);

			if (LocalTeam < 2 && P.DefenderTeamIndex == 1 - LocalTeam && P.PoweredBy(LocalTeam) || LocalTeam == 255 && P.DefenderTeamIndex < 2 && P.PoweredBy(1 - P.DefenderTeamIndex)) {
				// vulnerable enemy node/core
				C.DrawColor = (0.5 + 0.5 * Sin(5 * Level.TimeSeconds)) * Hud.HudColorHighLight + (0.5 - 0.5 * Sin(5 * Level.TimeSeconds)) * Hud.HudColorNormal;
			}
			else if (LocalTeam < 2 && PoweredBy(P, LocalTeam) && !PoweredBy(P, 1 - LocalTeam) && P.DefenderTeamIndex == LocalTeam || LocalTeam == 255 && P.DefenderTeamIndex < 2 && !P.PoweredBy(1 - P.DefenderTeamIndex)) {
				// own secure node/core
				C.DrawColor = Hud.GreenColor;
			}
			else if (LocalTeam < 2 && !PoweredBy(P, LocalTeam) || LocalTeam == 255 && !PoweredBy(P, 0) && !PoweredBy(P, 1)) {
				// secure enemy node/core or unpowered neutral node
				C.DrawColor = Hud.RedColor;
			}
			else {
				// own vulnerable node/core or capturable neutral node
				C.DrawColor = Hud.HudColorHighLight;
			}

			if (CountdownString != "") {
				C.Font = Hud.GetMediumFontFor(C);
				if (bDrawHealth && NodeName != "")
					C.SetPos(ScreenLocation.X - 0.5 * CounterXL, ScreenLocation.Y - 0.5 * CounterYL - TextYL);
				else if (bDrawHealth || NodeName != "")
					C.SetPos(ScreenLocation.X - 0.5 * CounterXL, ScreenLocation.Y - 0.5 * CounterYL - 0.5 * TextYL);
				else
					C.SetPos(ScreenLocation.X - 0.5 * CounterXL, ScreenLocation.Y - 0.5 * CounterYL);

				C.DrawTextClipped(CountdownString);
			}
			if (NodeName != "") {
				C.Font = Hud.GetConsoleFont(C);
				if (bDrawHealth)
					C.SetPos(ScreenLocation.X - 0.5 * TextXL, ScreenLocation.Y + 0.5 * CounterYL - TextYL);
				else
					C.SetPos(ScreenLocation.X - 0.5 * TextXL, ScreenLocation.Y + 0.5 * CounterYL - 0.5 * TextYL);

				C.DrawTextClipped(NodeName);
			}
		}
	}
	else {
		HealthMaxXL = Hud.HealthBarWidth;
		HealthYL    = Hud.HealthBarHeight;
	}
	if (bDrawHealth) {
		// keep the health bar even if overlaps crosshair
		C.ColorModulate.W = OldModW * VisibilityModW;

		HealthXL = HealthMaxXL * FMin(1.0, float(P.Health) / P.DamageCapacity);

		// draw health background
		C.DrawColor = Hud.WhiteColor;
		if (NodeName != "")
			C.SetPos(ScreenLocation.X - 0.5 * HealthMaxXL, ScreenLocation.Y + 0.5 * CounterYL + 0.5 * (TextYL - HealthYL));
		else
			C.SetPos(ScreenLocation.X - 0.5 * HealthMaxXL, ScreenLocation.Y + 0.5 * CounterYL - 0.5 * HealthYL);
		C.DrawTileStretched(Hud.HealthBarBackMat, HealthMaxXL, HealthYL);

		// draw actual health bar
		if (HealthXL / HealthMaxXL < 0.35)
			C.DrawColor = Hud.RedColor;
		else if (HealthXL / HealthMaxXL < 0.70)
			C.DrawColor = Hud.GoldColor;
		else
			C.DrawColor = Hud.GreenColor;

		if (NodeName != "")
			C.SetPos(ScreenLocation.X - 0.5 * HealthMaxXL, ScreenLocation.Y + 0.5 * CounterYL + 0.5 * (TextYL - HealthYL));
		else
			C.SetPos(ScreenLocation.X - 0.5 * HealthMaxXL, ScreenLocation.Y + 0.5 * CounterYL - 0.5 * HealthYL);
		C.DrawTileStretched(Hud.HealthBarMat, HealthXL, HealthYL);
	}

	C.ColorModulate.W = OldModW;
}


static function bool PoweredBy(ONSPowerCore P, byte Team)
{
	return P.PoweredBy(Team) || P.bFinalCore && P.DefenderTeamIndex == Team;
}


static function DrawBackgroundWithBorder(Canvas C, vector ScreenLocation, float XL, float YL, Material M, IntBox Coords, int Border, float Scale)
{
	local float X, Y;
	local int BorderX, BorderY;

	X = ScreenLocation.X - 0.5 * XL;
	Y = ScreenLocation.Y - 0.5 * YL;

	if (Coords.X1 > Coords.X2)
		BorderX = -Border;
	else
		BorderX = Border;
	if (Coords.Y1 > Coords.Y2)
		BorderY = -Border;
	else
		BorderY = Border;

	// top left
	C.SetPos(X - Border * Scale, Y - Border * Scale);
	C.DrawTile(M,  Border * Scale,  Border * Scale,  Coords.X1,            Coords.Y1,            BorderX,                              BorderY);

	// top middle
	C.SetPos(X, Y - Border * Scale);
	C.DrawTile(M,  XL,              Border * Scale,  Coords.X1 + BorderX,  Coords.Y1,            Coords.X2 - Coords.X1 - 2 * BorderX,  BorderY);

	// top right
	C.SetPos(X + XL, Y - Border * Scale);
	C.DrawTile(M,  Border * Scale,  Border * Scale,  Coords.X2 - BorderX,  Coords.Y1,            BorderX,                              BorderY);

	// middle left
	C.SetPos(X - Border * Scale, Y);
	C.DrawTile(M,  Border * Scale,  YL,              Coords.X1,            Coords.Y1 + BorderY,  BorderX,                              Coords.Y2 - Coords.Y1 - 2 * BorderY);

	// center
	C.SetPos(X, Y);
	C.DrawTile(M,  XL,              YL,              Coords.X1 + BorderX,  Coords.Y1 + BorderY,  Coords.X2 - Coords.X1 - 2 * BorderX,  Coords.Y2 - Coords.Y1 - 2 * BorderY);

	// middle right
	C.SetPos(X + XL, Y);
	C.DrawTile(M,  Border * Scale,  YL,              Coords.X2 - BorderX,  Coords.Y1 + BorderY,  BorderX,                              Coords.Y2 - Coords.Y1 - 2 * BorderY);

	// bottom left
	C.SetPos(X - Border * Scale, Y + YL);
	C.DrawTile(M,  Border * Scale,  Border * Scale,  Coords.X1,            Coords.Y2 - BorderY,  BorderX,                              BorderY);

	// bottom middle
	C.SetPos(X, Y + YL);
	C.DrawTile(M,  XL,              Border * Scale,  Coords.X1 + BorderX,  Coords.Y2 - BorderY,  Coords.X2 - Coords.X1 - 2 * BorderX,  BorderY);

	// bottom right
	C.SetPos(X + XL, Y + YL);
	C.DrawTile(M,  Border * Scale,  Border * Scale,  Coords.X2 - BorderX,  Coords.Y2 - BorderY,  BorderX,                              BorderY);
}


static final function string Trim(string S)
{
	while (Left(S, 1) == " " || Left(S, 1) == "  ")   S = Mid(S, 1);
	while (Right(S, 1) == " " || Right(S, 1) == "  ") S = Left(S, Len(S) - 1);

	return S;
}


function bool CheckVisibility(ONSPowerCore P)
{
	local vector X, Y, Z;

	if (ViewTarget != None && ViewTarget.Region.Zone.bDistanceFog && VSize(P.Location - CamLoc) > ViewTarget.Region.Zone.DistanceFogEnd)
		return false; // beyond distance fog end

	if (Level.TimeSeconds - P.LastRenderTime > 0.1 && (ONSPowerNode(P) == None || Level.TimeSeconds - ONSPowerNode(P).EnergySphere.LastRendertime > 0.1))
		return false; // not rendered, so definitely not visible

	// try cached results
	if (ONSPowerNodeSpecial(P) != None && Level.TimeSeconds - ONSPowerNodeSpecial(P).LastVisiblityCheckTime < 0.5 && VSize(ONSPowerNodeSpecial(P).LastVisibilityCamLoc - CamLoc) < 500)
		return ONSPowerNodeSpecial(P).bVisibilityCheckSuccess;
	if (ONSPowerCoreSpecial(P) != None && Level.TimeSeconds - ONSPowerCoreSpecial(P).LastVisiblityCheckTime < 0.5 && VSize(ONSPowerCoreSpecial(P).LastVisibilityCamLoc - CamLoc) < 500)
		return ONSPowerCoreSpecial(P).bVisibilityCheckSuccess;

	// LOS to center
	if (FastTrace(P.Location, CamLoc))
		return CacheVisibilitySuccess(P, True);

	if (ONSPowerNode(P) != None) {
		// LOS to top of energy sphere
		if (FastTrace(ONSPowerNode(P).EnergySphere.Location + vect(0,0,1.1) * ONSPowerNode(P).EnergySphere.CollisionHeight, CamLoc))
			return CacheVisibilitySuccess(P, True);
	}
	else {
		// LOS to top of core
		if (FastTrace(P.Location + vect(0,0,1.1) * P.CollisionHeight, CamLoc))
			return CacheVisibilitySuccess(P, True);
	}

	if (VSize(P.Location - CamLoc) < class'ONSHUDOnslaught'.default.HealthBarViewDist) {
		// close enough for more detailed check
		GetAxes(CamRot, X, Y, Z);

		// LOS to left or right side
		if (FastTrace(P.Location + Y * P.CollisionRadius, CamLoc) || FastTrace(P.Location - Y * P.CollisionRadius, CamLoc))
			return CacheVisibilitySuccess(P, True);

		if (ONSPowerNode(P) != None) {
			// LOS to bottom of energy sphere
			if (FastTrace(ONSPowerNode(P).EnergySphere.Location - vect(0,0,1.1) * ONSPowerNode(P).EnergySphere.CollisionHeight, CamLoc))
				return CacheVisibilitySuccess(P, True);

			// LOS to left or right side of energy sphere
			if (FastTrace(ONSPowerNode(P).EnergySphere.Location + Y * ONSPowerNode(P).EnergySphere.CollisionRadius, CamLoc) || FastTrace(ONSPowerNode(P).EnergySphere.Location - Y * ONSPowerNode(P).EnergySphere.CollisionRadius, CamLoc))
				return CacheVisibilitySuccess(P, True);
		}
		else {
			// LOS to top left or right edge
			if (FastTrace(P.Location + vect(0,0,1) * P.CollisionHeight + Y * P.CollisionRadius, CamLoc) || FastTrace(P.Location + vect(0,0,1) * P.CollisionHeight - Y * P.CollisionRadius, CamLoc))
				return CacheVisibilitySuccess(P, True);
		}
	}

	// not visible
	return CacheVisibilitySuccess(P, False);
}


function bool CacheVisibilitySuccess(ONSPowerCore P, bool bSuccess)
{
	if (ONSPowerNodeSpecial(P) != None) {
		ONSPowerNodeSpecial(P).LastVisiblityCheckTime  = Level.TimeSeconds;
		ONSPowerNodeSpecial(P).LastVisibilityCamLoc    = CamLoc;
		ONSPowerNodeSpecial(P).bVisibilityCheckSuccess = bSuccess;
	}
	else if (ONSPowerCoreSpecial(P) != None) {
		ONSPowerCoreSpecial(P).LastVisiblityCheckTime  = Level.TimeSeconds;
		ONSPowerCoreSpecial(P).LastVisibilityCamLoc    = CamLoc;
		ONSPowerCoreSpecial(P).bVisibilityCheckSuccess = bSuccess;
	}
	return bSuccess;
}


static function color LerpColor(float Alpha, color A, color B)
{
	A.R = Round(Lerp(Alpha, A.R, B.R));
	A.G = Round(Lerp(Alpha, A.G, B.G));
	A.B = Round(Lerp(Alpha, A.B, B.B));
	A.A = Round(Lerp(Alpha, A.A, B.A));

	return A;
}


//=============================================================================
// Default values
//=============================================================================

defaultproperties
{
     BeaconTexture=Texture'HUDContent.Generic.HUD'
     BeaconBGCoords=(Y1=110,X2=166,Y2=163)
     BeaconBGBorder=7
     CrosshairArea=(X1=0.400000,Y1=0.400000,X2=0.600000,Y2=0.600000)
}
