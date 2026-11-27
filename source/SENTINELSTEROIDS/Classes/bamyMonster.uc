class bamyMonster extends Monster
Placeable;
var()	int					xHealth;
var()	float	InvalidityMomentumSize;

var()  array<class<DamageType> >	ReducedDamTypes;
var()  float	ReducedDamPct;
var()  array<class<DamageType> >	WeakDamTypes;
var()  float	WeakDamPct;
var()	string	MonsterName;
var()  bool	bReduceDamPlayerNum; //ReduceDamage by Players Number
var()  bool	bNoTelefrag; //dont get telefragged
var() float RegenPerSecond;

event EncroachedBy( actor Other )
{
	if ( xPawn(Other) != None && bNoTelefrag)
		return;

	super.EncroachedBy(Other);
}

event PreBeginPlay()
{
    SetTimer(1.0,true);

}

simulated function bool ForceDefaultCharacter()
{
	return false;		// never replace monsters w/ default character
}

function Timer()
{
  	if (Self != None && Self.Health < Self.HealthMax )
        {
            Self.Health = Min( Self.Health+RegenPerSecond, Self.HealthMax );
        }

}

event PostBeginPlay()
{
	Super.PostBeginPlay();
	if(xHealth!=0)
		Health=xHealth;

}

function TakeDamage( int Damage, Pawn instigatedBy, Vector hitlocation,
						vector momentum, class<DamageType> damageType)
{
	local int i;
	local float DamageProb;

	if(InvalidityMomentumSize>VSize(momentum))
		momentum=vect(0,0,0);

	for(i=0;i<ReducedDamTypes.length;i++)
		if(damageType==ReducedDamTypes[i])
			Damage*=ReducedDamPct;

	for(i=0;i<WeakDamTypes.length;i++)
		if(damageType==WeakDamTypes[i])
			Damage*=WeakDamPct;
	if(Damage>0)
	{
		if(bReduceDamPlayerNum)
		{
			DamageProb=float(Damage)/(Level.Game.NumPlayers+Level.Game.NumBots);
			if(DamageProb<1 && Frand()<DamageProb)
				Damage=1;
			else
				Damage=DamageProb;

		}
	}
	super.TakeDamage(Damage,instigatedBy,hitlocation,momentum,damageType);
}
simulated function SpawnGiblet( class<Gib> GibClass, Vector Location, Rotator Rotation, float GibPerterbation )
{
    local Gib Giblet;
    local Vector Direction, Dummy;

    if( (GibClass == None) || class'GameInfo'.static.UseLowGore() )
        return;

	Instigator = self;
    Giblet = Spawn( GibClass,,, Location, Rotation );

    if( Giblet == None )
        return;

	Giblet.SetDrawScale(Giblet.DrawScale * (CollisionRadius+CollisionHeight)/69); // 69 = 25 + 44
    GibPerterbation *= 32768.0;
    Rotation.Pitch += ( FRand() * 2.0 * GibPerterbation ) - GibPerterbation;
    Rotation.Yaw += ( FRand() * 2.0 * GibPerterbation ) - GibPerterbation;
    Rotation.Roll += ( FRand() * 2.0 * GibPerterbation ) - GibPerterbation;

    GetAxes( Rotation, Dummy, Dummy, Direction );

    Giblet.Velocity = Velocity + Normal(Direction) * 512.0;
}
function bool HasRangedAttack();
function Fire( optional float F )
{
	local Actor BestTarget;
    local float bestAim, bestDist;
    local vector FireDir, X,Y,Z;
    
    bestAim = 0.90;
    GetAxes(Controller.Rotation,X,Y,Z);
    FireDir = X;
    BestTarget = Controller.PickTarget(bestAim, bestDist, FireDir, GetFireStart(X,Y,Z), 6000); 
    RangedAttack(BestTarget);
}

defaultproperties
{
     InvalidityMomentumSize=1500.000000
     ReducedDamPct=0.500000
     WeakDamPct=2.000000
     RegenPerSecond=5.000000
     bNoDefaultInventory=True
     HealthMax=300.000000
     Health=280
}
