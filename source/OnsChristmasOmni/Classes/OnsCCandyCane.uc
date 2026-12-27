//=============================================================================
// OnsCCandyCane -- candy cane on a weapon locker, from TheCatcher's Candy Canes V1.1.
// Client-side only (never replicated): OnsCClient puts one on every locker. The original spawned
// them on the server, which took a network channel for each cane a player could see.
//=============================================================================
class OnsCCandyCane extends Actor;

// Mesh carried out of MutCandyCanesV11.u (see Resources\README.txt); its texture is DXT1 here.
#exec OBJ LOAD FILE=..\OnsChristmasOmni\Resources\CandyCaneRes.u PACKAGE=OnsChristmasOmni
#exec TEXTURE IMPORT NAME=CandyCaneTex FILE=Textures\CandyCaneTex.tga DXT=1

defaultproperties
{
     DrawType=DT_StaticMesh
     StaticMesh=StaticMesh'OnsChristmasOmni.CandyCaneUsx'
     RemoteRole=ROLE_None
     bGameRelevant=True
     Skins(0)=Texture'OnsChristmasOmni.CandyCaneTex'
}
