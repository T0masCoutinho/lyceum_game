class_name LevelData
extends Resource

@export var display_name: String = "Opponent"
@export var portrait: Texture2D
@export_range(1, 5) var difficulty: int = 1
@export_file("*.tscn") var scene_path: String
@export var opponent: Debater
