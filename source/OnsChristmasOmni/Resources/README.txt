OnsChristmasOmni - rebuilt from the 2023 System\OnsChristmasV21.u on 2026-12-12

Build:  build.bat  (output also copied to System\ here)

Classes\     decompiled V21 classes, renamed to OnsChristmasOmni, plus fixes needed to compile on 3369:
               - Actor.Mesh / Actor.StaticMesh are const: the energy sphere uses LinkMesh(), cores use
                 SetStaticMesh(). The old "Core.Default.StaticMesh = Tree" writes cannot compile (the
                 3369 compiler also rejects const through out parameters), so OnsChristmasOmni remembers
                 the tree per core class (RememberTreeMesh) and re-applies it in the Tick after a round
                 reset (RestoreTreeMeshes), which is when ONSPowerCore.PowerCoreReset() reads that default.
Resources\OnsChristmasRes.u
             binary carrier for the 10 assets other than the wreath (6 textures, 3 tree static meshes,
             k_SantaHat). The original OnsChristmasUkx.ukx / HolidayFunMesh.ukx / OnsChristmasUsx.usx
             are lost. Made with Tools\MakeCarrier.mac: OBJ LOAD the original .u, OBJ SAVEPACKAGE it once
             to force lazy data in, OBJ RENAME each asset into OnsChristmasRes, OBJ SAVEPACKAGE.
             (Run it from a throwaway package whose class has "#exec EXEC <path to MakeCarrier.mac>",
             built with ucc make -ini=<absolute path>.)
             Textures\OnsChristmasV21.utx (found later) holds the same 6 textures at the same sizes.
Resources\Exported\
             umodel reference copies: the original wreath and the stock ONSWeapons-A.PowerNode mesh.
             Inputs to Models\make_wreath_psk.py.
Models\XMasWreathNull.psk
             the wreath rebuilt by Models\make_wreath_psk.py:
               python -I Models\make_wreath_psk.py Resources\Exported\XMasWreathNull_original.psk
                         Resources\Exported\PowerNode_stock.psk Models\XMasWreathNull.psk
             Same geometry and size as V21, but on the stock PowerNode skeleton and centered on the
             EnergyInducers pivot. V21's skeleton was rooted on EnergyDome, so the sphere's
             face-the-player turn rolled the wreath sideways, and its spin axis was 2.2 deg off
             vertical and 3.4 units off the ring's center.
Original\    untouched copy of the 2023 OnsChristmasV21.u

Santa bags (added 2026-12-25, from System\MutSantaBagsV11.u, TheCatcher's Santa Bags V1.1)
Classes\OnsCClient.uc
             the only replicated actor, one for all players: one network channel per connection. It
             replaces the per-player OnsCClient and OnsCHats. Each client makes its own trees, hats, bags
             and heads; the server only sends the options, the tree colors and each player's head count.
Resources\SantaBagRes.u
             binary carrier for the bag mesh (k_SantaBag). Made with Tools\MakeBagCarrier.mac, run the same
             way as MakeCarrier.mac, from a throwaway package folder G:\UT2004\BagCarrierTmp.
Textures\SantaBagTex*.tga
             the bag textures, exported from MutSantaBagsV11.u and flipped for UCC. They are imported as
             DXT1 (43 KB each); the original had them uncompressed (350 KB each).
Original\MutSantaBagsV11.u
             untouched copy of the original

Candy canes (added 2026-12-27, from System\MutCandyCanesV11.u, TheCatcher's Candy Canes V1.1)
Classes\OnsCCandyCane.uc
             spawned by each client for itself (OnsCClient.PlaceCandyCanes), so the canes take no network
             channels. The original's were server actors: one channel per visible cane, on top of the
             locker's own (lockers are bAlwaysRelevant).
Resources\CandyCaneRes.u
             binary carrier for the cane mesh (CandyCaneUsx). Made with Tools\MakeCaneCarrier.mac, run the
             same way as MakeCarrier.mac, from a throwaway package folder G:\UT2004\CaneCarrierTmp.
Textures\CandyCaneTex.tga
             the cane texture, exported from MutCandyCanesV11.u and flipped for UCC. Imported as DXT1 with
             mipmaps (43 KB); the original had it uncompressed without them (256 KB).
Original\MutCandyCanesV11.u
             untouched copy of the original
