class_name Debater

extends Resource

enum DebateStrat {PATTERN, RANDOM, REACTIVE}

@export var display_name: String
@export var strategy: DebateStrat = DebateStrat.RANDOM
@export_range(2, 4) var break_threshold: int = 2  #This is the combo threshold to score a point
@export var pool: Array[DebateArgument] = []
