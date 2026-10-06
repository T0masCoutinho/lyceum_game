class_name TypeChart
extends RefCounted

#List of Argument Types
enum Type {LOGIC, RELIGION, SOCIETY, ETHICS}
#List of Lists of outcomes
enum Result {Loss = -1, Neutral = 0, Win = 1 }

# Dictionary of who beats whom
const BEATS:= {
	Type.LOGIC: Type.RELIGION,
	Type.RELIGION: Type.SOCIETY,
	Type.SOCIETY: Type.ETHICS,
	Type.ETHICS: Type.LOGIC,
}

#Matchup function
static func matchup(attacker: Type, defender: Type) -> Result: # receives arguments attacker and defender. Both fucntion arguments are Argument types.
	if BEATS[attacker] == defender: #If attacker beats defender
		return Result.Win # matchup = win
	if BEATS[defender] == attacker: # If defender beats attacker
		return Result.Loss # matchup = loss
	return Result.Neutral # else matchup = neutral
	
# These two functions are for the Opponent Info Popup
static func beaten_by(type: Type) -> Type:
	return BEATS.find_key(type) #Type A is weak to Type B if they are the corresponding key in the dictionary

static func beats(type: Type) -> Type:
	return BEATS[type] #Type A is strong to Type B if they are the corresponding key in the dictionary
		
