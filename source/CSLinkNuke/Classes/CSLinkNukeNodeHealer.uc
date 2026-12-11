class CSLinkNukeNodeHealer extends Actor;

// Heals, captures or flips the power node a nuke went off next to. Spawned by the projectile
// with Owner = the node, then Start()ed right away; it destroys itself in the same tick when
// there is nothing to do, so clients only ever receive healers that are actually healing.
// All the logic runs on the server; clients just show the heal effect.

var ONSPowerNode PowerNode;
var Controller HealerController; // shooter's controller: outlives the shooter's pawn
var byte Team;
var int HealthInc;
var float TimeLeft;
var CSLinkNukeHealEffect HealEffect;

const HEAL_INTERVAL = 0.1;

replication
{
	reliable if ( bNetInitial && Role == ROLE_Authority )
		PowerNode;
}

simulated function Destroyed()
{
	if ( HealEffect != None )
		HealEffect.Destroy();
}

// Net clients. (On the server this runs during Spawn, before Start sets PowerNode.)
simulated function PostNetBeginPlay()
{
	if ( PowerNode != None )
	{
		HealEffect = Spawn(class'CSLinkNuke.CSLinkNukeHealEffect', self,, PowerNode.Location);
		if ( HealEffect != None )
			HealEffect.SetBase(PowerNode);
	}
}

// Server. NewTeam / C are the shooter's team and controller, captured when the nuke was fired;
// InstigatedBy is the shooter's current pawn (their vehicle if they got in one since; None while dead).
function Start(byte NewTeam, Controller C, Pawn InstigatedBy, bool bFlip)
{
	local int RestoreHealth;

	PowerNode = ONSPowerNode(Owner);
	if ( PowerNode == None || NewTeam > 1 )
	{
		Destroy();
		return;
	}
	Team = NewTeam;
	HealerController = C;

	// Live enemy node (the blast usually destroyed it already).
	if ( PowerNode.DefenderTeamIndex != Team
		&& (PowerNode.CoreStage == 0 || PowerNode.CoreStage == 2 || PowerNode.CoreStage == 5) )
	{
		if ( !bFlip )
		{
			Destroy();
			return;
		}

		// Knock it out so it can be flipped, then give it back its health once it's ours.
		// The damage type is bDelayedDamage, so this is credited even if the shooter is dead.
		// Cleared afterwards: nothing else does, and it would credit later delayed damage to C.
		RestoreHealth = PowerNode.Health;
		PowerNode.DelayedDamageInstigatorController = C;
		PowerNode.TakeDamage(10 * PowerNode.DamageCapacity, InstigatedBy, PowerNode.Location, vect(0,0,0), class'CSLinkNuke.CSLinkNukeDamTypeLinkNuke');
		PowerNode.DelayedDamageInstigatorController = None;

		// Survived: shielded / not linked to our team.
		if ( PowerNode.CoreStage == 0 || PowerNode.CoreStage == 2 || PowerNode.CoreStage == 5 )
		{
			Destroy();
			return;
		}
	}

	// Destroyed or neutral: start construction for our team. Unlike NeutralCore.Bump this
	// also works for a shooter who is in a vehicle or dead, and skips DestroyedCore's 2s wait.
	if ( !(PowerNode.CoreStage == 0 || PowerNode.CoreStage == 2 || PowerNode.CoreStage == 5) )
	{
		if ( !PowerNode.PoweredBy(Team) )
		{
			if ( PlayerController(C) != None )
				PlayerController(C).ReceiveLocalizedMessage(class'ONSOnslaughtMessage', 6);
			Destroy();
			return;
		}

		PowerNode.NetUpdateTime = Level.TimeSeconds - 1;
		PowerNode.DefenderTeamIndex = Team;
		PowerNode.Constructor = C;
		PowerNode.GotoState('Reconstruction');
		PowerNode.NotifyUpdateLinks();
		if ( RestoreHealth > 0 )
			PowerNode.Health = RestoreHealth;
	}

	TimeLeft = class'MutUseLinkNuke'.default.NodeHealDuration;
	HealthInc = class'MutUseLinkNuke'.default.NodeHealRate;
	if ( TimeLeft <= 0 || HealthInc <= 0 )
	{
		Destroy();
		return;
	}

	SetTimer(HEAL_INTERVAL, true);
	if ( Level.NetMode != NM_DedicatedServer )
	{
		HealEffect = Spawn(class'CSLinkNuke.CSLinkNukeHealEffect', self,, PowerNode.Location);
		if ( HealEffect != None )
			HealEffect.SetBase(PowerNode);
	}
}

// Server only.
function Timer()
{
	local int Amount;
	local ONSPlayerReplicationInfo PRI;

	// Stop once the node is destroyed or changes hands.
	if ( PowerNode == None || PowerNode.DefenderTeamIndex != Team
		|| !(PowerNode.CoreStage == 0 || PowerNode.CoreStage == 2 || PowerNode.CoreStage == 5) )
	{
		Destroy();
		return;
	}

	// ONSPowerCore.HealDamage without its Health > 0 / TeamLink checks, so it also heals a
	// node that has only just started reconstructing (Health 0).
	if ( PowerNode.Health < PowerNode.DamageCapacity )
	{
		Amount = Min(HealthInc * PowerNode.LinkHealMult, PowerNode.DamageCapacity - PowerNode.Health);
		PowerNode.Health += Amount;
		if ( HealerController != None )
		{
			PRI = ONSPlayerReplicationInfo(HealerController.PlayerReplicationInfo);
			if ( PRI != None )
				PRI.AddHealBonus(Amount * 0.5 / PowerNode.DamageCapacity * PowerNode.Score);
		}

		PowerNode.NetUpdateTime = Level.TimeSeconds - 1;
		PowerNode.HealingTime = Level.TimeSeconds;
		PowerNode.LastHealedBy = HealerController;

		if ( PowerNode.NodeHealEffect == None )
		{
			PowerNode.NodeHealEffect = Spawn(class'ONSNodeHealEffect', PowerNode,, PowerNode.Location + vect(0,0,363));
			PowerNode.NodeHealEffect.AmbientSound = PowerNode.HealingSound;
			if ( Level.NetMode == NM_DedicatedServer )
				PowerNode.NodeHealEffect.LifeSpan = 5000.0;
		}
		// ONSPowerCore.Tick removes NodeHealEffect 0.5s after the last heal, but it switches
		// itself off when idle; HealDamage re-enables it the same way.
		PowerNode.Enable('Tick');
	}
	else if ( Level.TimeSeconds - PowerNode.HealingTime < 0.5 )
		PowerNode.PlaySound(PowerNode.HealedSound, SLOT_Misc, 5.0);

	TimeLeft -= HEAL_INTERVAL;
	if ( TimeLeft <= 0 )
		Destroy();
}

defaultproperties
{
     DrawType=DT_None
     bAlwaysRelevant=True
     // Nothing changes after the initial replication; Destroy still closes the channel at once.
     NetUpdateFrequency=1.000000
}
