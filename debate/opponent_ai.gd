class_name DebaterAI
extends RefCounted

static func pick_argument(debater: Debater, tick: int, player_play: DebateArgument, repeat_count: int = 0) -> DebateArgument:
	if debater.pool.is_empty():
		return null
	if player_play != null and repeat_count >= debater.adapt_after and not debater.adapt_pool.is_empty():
		var chance := minf(debater.adapt_step * (repeat_count - debater.adapt_after + 1), debater.adapt_cap)
		var roll := randf()
		var fired := roll < chance
		print("ADAPT streak=%d chance=%.2f roll=%.2f -> %s" % [
			repeat_count, chance, roll, "FIRED" if fired else "missed"
		])
		if fired:
			var answers := debater.adapt_pool.filter(func(c: DebateArgument) -> bool:
				return TypeChart.matchup(c.arg_type, player_play.arg_type) == TypeChart.Result.Win)
			if not answers.is_empty():
				return answers.pick_random()
			print("ADAPT fired, but adapt_pool has no card that beats ", player_play.arg_type)
	match debater.strategy:
		Debater.DebateStrat.PATTERN:
			return debater.pool[tick % debater.pool.size()]
		Debater.DebateStrat.RANDOM: 
			return debater.pool.pick_random()
		Debater.DebateStrat.REACTIVE:		
			if player_play == null:
				return debater.pool.pick_random()
			var wins := debater.pool.filter(
				func(candidate: DebateArgument) -> bool:
					return TypeChart.matchup(candidate.arg_type, player_play.arg_type) == TypeChart.Result.Win
					)
			if wins.is_empty():
				return debater.pool.pick_random()
			return wins.pick_random()
	return null
			

	
