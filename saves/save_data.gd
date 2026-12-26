class_name SaveData
extends Resource

@export var version: int = 1
@export var levels_unlocked: int = 0
@export var saved_at: int = 0

# Debate snapshot (manual saves only)
@export var in_debate: bool = false
@export var level_path: String = ""
@export var level_index: int = 0
@export var phase: int = 0
@export var player_points: int = 0
@export var opponent_points: int = 0
@export var player_combo: int = 0
@export var opponent_combo: int = 0
@export var opponent_tick: int = 0
@export var repeat_type: int = -1
@export var repeat_count: int = 0
@export var hand: Array[DebateArgument] = []
@export var opponent_arg: DebateArgument = null
