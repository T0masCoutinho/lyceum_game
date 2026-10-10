class_name DebaterAI
extends RefCounted

static func pick_argument(debater: Debater, tick: int, player_play: DebateArgument ) -> DebateArgument:
	if debater.pool.is_empty():
		return null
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
			

	
