//=============================================================================
// OnsCBag -- Santa bag (see OnsCWearable), from TheCatcher's Santa Bags V1.1.
// It fills up with the heads of the player's victims and spills them when the player dies.
//=============================================================================
class OnsCBag extends OnsCWearable;

// Mesh carried out of MutSantaBagsV11.u (see Resources\README.txt); its textures are DXT1 here.
#exec OBJ LOAD FILE=..\OnsChristmasOmni\Resources\SantaBagRes.u PACKAGE=OnsChristmasOmni
#exec TEXTURE IMPORT NAME=SantaBagTex FILE=Textures\SantaBagTex.tga DXT=1
#exec TEXTURE IMPORT NAME=SantaBagTexBlue FILE=Textures\SantaBagTexBlue.tga DXT=1
#exec TEXTURE IMPORT NAME=SantaBagTexGreen FILE=Textures\SantaBagTexGreen.tga DXT=1
#exec TEXTURE IMPORT NAME=SantaBagTexGold FILE=Textures\SantaBagTexGold.tga DXT=1
#exec MESH SETTEXTURE MESH=k_SantaBag NUM=0 TEXTURE=SantaBagTex

// Client side limits (UT2004.ini, [OnsChristmasOmni.OnsCBag]) on the heads that fall out of a
// bag. -1: no limit of its own. MaxDroppedHeads wins over MinDroppedHeads.
var config int MinDroppedHeads, MaxDroppedHeads;

var Material TeamSkins[4];
var Material InvisMaterial;
var int  PlayerID;		// kept here: a pawn has no PlayerReplicationInfo while it drives
var int  Heads;
var byte TeamSkin;
var bool bInvis;

final function SetTeamSkin(byte NewTeam)
{
	TeamSkin = NewTeam;
	Skins[0] = TeamSkins[Min(NewTeam, 3)];
}

final function SetInvis(bool bNewInvis)
{
	bInvis = bNewInvis;
	if ( bInvis )
		SetOverlayMaterial(InvisMaterial, 20000, true);
	else
		SetOverlayMaterial(None, 0.0, true);
}

// The bag grows from its empty size to full size. MaxHeads 0: heads are off, always full size.
final function SetHeads(int NewHeads, int MaxHeads, float EmptyWidth, float EmptyDepth)
{
	local vector Scale;
	local float Full;

	Heads = NewHeads;
	Scale = default.DrawScale3D;
	if ( MaxHeads > 0 )
	{
		Full = float(NewHeads) / MaxHeads;
		Scale.X *= EmptyWidth + (1.0 - EmptyWidth) * Full;
		Scale.Y *= EmptyDepth + (1.0 - EmptyDepth) * Full;
	}
	SetDrawScale3D(Scale);
}

function FlyOff(Pawn P)
{
	local vector v;

	Super.FlyOff(P);

	v = VRand();
	v.X += 200 * FRand() - 100;
	v.Y += 200 * FRand() - 100;
	v.Z = 200 + 100 * FRand();
	Velocity = v << P.Rotation;

	if ( Heads > 0 )
		SetTimer(0.85, false);
}

// The heads fall out in mid-air.
function Timer()
{
	local int i;
	local rotator R;
	local OnsCBagHead H;

	i = Max(Heads, MinDroppedHeads);
	if ( MaxDroppedHeads >= 0 )
		i = Min(i, MaxDroppedHeads);
	R = Rotation * FRand();
	while ( i-- > 0 )
	{
		H = Spawn(class'OnsCBagHead',,, Location, R);
		if ( H != None )
			H.FlyOff(R);
	}
}

defaultproperties
{
     MinDroppedHeads=-1
     MaxDroppedHeads=-1
     TeamSkins(0)=Texture'OnsChristmasOmni.SantaBagTex'
     TeamSkins(1)=Texture'OnsChristmasOmni.SantaBagTexBlue'
     TeamSkins(2)=Texture'OnsChristmasOmni.SantaBagTexGreen'
     TeamSkins(3)=Texture'OnsChristmasOmni.SantaBagTexGold'
     InvisMaterial=FinalBlend'XEffectMat.Combos.InvisOverlayFB'
     WearBone="Spine"
     WearOffset=(X=15.000000,Y=10.000000)
     WearRotation=(Pitch=-15000)
     Mesh=SkeletalMesh'OnsChristmasOmni.k_SantaBag'
     DrawScale3D=(X=0.600000,Y=0.600000,Z=0.600000)
     Skins(0)=Texture'OnsChristmasOmni.SantaBagTex'
}
