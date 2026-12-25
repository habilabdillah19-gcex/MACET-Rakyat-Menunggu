class_name Mission
extends RefCounted
## The extra task of a level. It never decides whether the level is passed, it earns a star.

## CLEAN and EARLY are limits: they hold until the count is passed. The others are counted up.
enum Kind { COMBO, BULLSEYE, UMBRELLA, CROWD, DOUBLE, CLEAN, EARLY }

var kind: Kind
var count: int


func _init(mission_kind := Kind.COMBO, amount := 2) -> void:
	kind = mission_kind
	count = amount


## From {"kind": "combo", "count": 2}.
static func from_json(data: Dictionary) -> Mission:
	var found := Kind.keys().find(String(data.kind).to_upper())
	assert(found >= 0, "Unknown mission " + data.kind)
	return Mission.new(found as Kind, int(data.count))


func text() -> String:
	match kind:
		Kind.COMBO: return "Kena %d kali berturut-turut" % count
		Kind.BULLSEYE: return "Lempar masuk lewat atap %d kali" % count
		Kind.UMBRELLA: return "Jatuhkan payungnya %d kali" % count
		Kind.CROWD: return "Ajak warga menyerbu %d kali" % count
		Kind.DOUBLE: return "Kena %d kali dalam satu rombongan" % count
		Kind.CLEAN: return "Meleset paling banyak %d kali" % count
		_: return "Selesai sebelum rombongan ke-%d" % (count + 1)


## Short version for the panel while playing.
func status(round: ThrowRound) -> String:
	var label: String = ["Beruntun", "Lewat atap", "Payung jatuh", "Serbuan", "Satu rombongan", "Meleset", "Rombongan"][kind]
	return "%s %d/%d" % [label, _number(round), count]


func done(round: ThrowRound) -> bool:
	return _number(round) <= count if is_limit() else _number(round) >= count


func is_limit() -> bool:
	return kind == Kind.CLEAN or kind == Kind.EARLY


func _number(round: ThrowRound) -> int:
	return [round.best_combo, round.bullseyes, round.umbrellas, round.crowds_started, round.best_pass_hits,
		round.misses, round.passes_started][kind]
