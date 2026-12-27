// ============================================================================
// Link Goliath shell link
// Links a teammate to the Link Goliath for a while after its shell landed near
// them. It's a hidden link beam, server only, so the link vehicles count it like
// any other (see LinkChain): the tank and whoever links the tank. A tank only has
// one, because every link counter expects a linker to have a single target.
// ============================================================================
class LinkGoliathShellLink extends LinkBeamEffect;

var Controller Healer;		// Who fired the shell
var LinkGun Gun;			// Player on foot: the link gun that got our links, and how many
var int GunLinks;

// Starts the link. When another shell lands before it runs out, renews it or moves it to a new target.
function LinkTo(Pawn Target, Controller C, float Duration)
{
	local bool bNew;

	Healer = C;
	LifeSpan = Duration;

	RemoveGunLinks();
	if (LinkedPawn != Target)
	{
		bNew = true;
		LinkedPawn = Target;
		SetTimer(0.1, true);
	}
	if (Vehicle(Target) == None)
		AddGunLinks();
	Timer();

	if (bNew && !bDeleteMe)
		Target.PlaySound(Sound'WeaponSounds.LinkGun.LinkActivated', SLOT_None);
}

event Timer()
{
	if (Owner == None || LinkedPawn == None || LinkedPawn.Health <= 0 || Healer == None)
		Destroy();
	// Vehicles only count linkers while they are being healed, an empty heal is enough
	else if (Vehicle(LinkedPawn) != None)
		LinkedPawn.HealDamage(0, Healer, class'DamTypeLinkGoliathShell');
	else if (!HasGunLinks())
		Destroy();
}

// Link guns keep a running total instead of counting, so work out what we add to it.
// Pawns that already link this player some other way don't count twice.
function AddGunLinks()
{
	local LinkFire LF;
	local Pawn P;
	local int Unused;

	Gun = LinkGun(LinkedPawn.Weapon);
	if (Gun == None)
		return;

	P = LinkedPawn;
	GunLinks = class'LinkChain'.static.CountLinkers(P, Unused);
	LinkedPawn = None;
	GunLinks -= class'LinkChain'.static.CountLinkers(P, Unused);
	LinkedPawn = P;

	// Pass it on down the link chain, like the stock link gun. False means they are linking us.
	LF = LinkFire(Gun.GetFireMode(1));
	if (GunLinks > 0 && LF != None && LF.AddLink(GunLinks, Pawn(Owner)))
		Gun.Links += GunLinks;
	else
		Gun = None;
}

// Switching weapons resets the gun's total, so then there is nothing left to take back
function bool HasGunLinks()
{
	return Gun != None && LinkedPawn != None && LinkedPawn.Weapon == Gun && Gun.Links >= GunLinks;
}

function RemoveGunLinks()
{
	if (HasGunLinks())
	{
		LinkFire(Gun.GetFireMode(1)).RemoveLink(GunLinks, Pawn(Owner));
		Gun.Links -= GunLinks;
	}
	Gun = None;
}

simulated function Destroyed()
{
	RemoveGunLinks();
	Super.Destroyed();
}

// No beam to draw or move
simulated function Tick(float DT);

// ============================================================================

defaultproperties
{
     RemoteRole=ROLE_None
     bNotOnDedServer=False // or an emitter that isn't replicated deletes itself on a dedicated server
     bHidden=True
     mStartParticles=0
     bDynamicLight=False
     LightType=LT_None
}
