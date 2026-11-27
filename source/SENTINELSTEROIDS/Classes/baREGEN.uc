//=============================================================================
// SentinelArmour - Protects sentinel from a fraction of damage.
// http://come.to/MrEvil
//=============================================================================
class baREGEN extends baSentinelArmour;

//var() Float Timer;

function InitFor(baSentinel S)
{
	Super.InitFor(S);

  	if (S != None && S.Health < S.HealthMax )
        {
            S.Health = Min( S.Health+15, S.HealthMax );
        }
}

function RemoveUpgrade(optional bool bRemoveAll)
{
	Super.RemoveUpgrade(bRemoveAll);
}

defaultproperties
{
     UpgradeName="NANOArmour"
}
