class_name Debater

extends Resource

enum DebateStrat {PATTERN, RANDOM, REACTIVE}

@export var display_name: String
@export_multiline var description: String = ""
@export var strategy: DebateStrat = DebateStrat.RANDOM
@export_range(2, 4) var break_threshold: int = 2  #This is the combo threshold to score a point
@export var pool: Array[DebateArgument] = []
@export var pool_order: Array[TypeChart.Type] = []

@export_group("Adaptation")
@export var adapt_pool: Array[DebateArgument] = []   # cards he "learns" mid-debate
@export var adapt_after: int = 3                     # repeats before he starts adapting
@export_range(0.0, 1.0) var adapt_step: float = 0.25 # chance gained per extra repeat
@export_range(0.0, 1.0) var adapt_cap: float = 0.9   # never fully guaranteed
@export var adapt_order: Array[TypeChart.Type] = []
