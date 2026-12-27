class_name FightSide
extends RefCounted

## Eén bende in een zelf ingesteld gevecht: wie er meedoen, en na afloop hoe ze het deden.

var gang: Gang
var members: Array[GangMember] = []
var perks := {}               # wat haar thuisbasis in het gevecht doet, zie Battle.perks
# Na het gevecht
var standing: Array[GangMember] = []
var kills := {}               # personage -> hoeveel vijanden het uitschakelde
var damage := {}              # personage -> schade die het uitdeelde

## Dezelfde mensen zoals ze nu zijn, voor een nieuw gevecht. Dat verandert dan niets aan deze.
func copy() -> FightSide:
	var other := FightSide.new()
	other.gang = gang
	other.perks = perks
	for m in members:
		other.members.append(GangMember.from_save_data(m.to_save_data().duplicate(true)))
	return other

func total_kills() -> int:
	return kills.values().reduce(func(sum, n): return sum + n, 0)

func total_damage() -> int:
	return damage.values().reduce(func(sum, n): return sum + n, 0)

## Wie de meeste vijanden uitschakelde. Bij gelijke stand telt de schade.
func best() -> GangMember:
	return members.reduce(func(a, b): return b if _score(b) > _score(a) else a, members[0])

func _score(member: GangMember) -> float:
	return kills.get(member, 0) * 100000.0 + damage.get(member, 0)
