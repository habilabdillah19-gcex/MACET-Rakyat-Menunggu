class_name Make
extends RefCounted
## Small levels and sessions for the tests.


static func level(id := 1) -> LevelDefinition:
	var l := LevelDefinition.new()
	l.id = id
	l.distance = 14.0
	l.speed = 5.0
	l.charge_seconds = 1.5
	l.shoes = 4
	l.required_hits = 2
	l.plays_story = id == 1
	return l


static func session(save: Variant = null, count := 3) -> GameSession:
	var levels: Array[LevelDefinition] = []
	for i in count:
		levels.append(level(i + 1))
	return GameSession.new(LevelCatalog.new(levels), LevelProgress.new(save, count))


## Level 2 has no story, so this lands directly in play.
static func playing() -> GameSession:
	var s := session({"schemaVersion": 1, "maxUnlockedLevel": 2})
	s.start_level(2)
	s.begin()
	return s


static func finish(s: GameSession, win: bool) -> void:
	var player := Bot.new(s.level, 0.0, 0.0, 1)
	for i in 60 * 200:
		if s.phase != GameSession.Phase.PLAYING:
			return
		if win:
			player.act(s.round, 1.0 / 60.0)
		elif s.press():
			s.release()  # too weak to get anywhere
		s.tick(1.0 / 60.0)
