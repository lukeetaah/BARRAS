class_name FootballTeam
extends Node

var team_id: int = 0
var display_name: String = "Los del Puente"
var primary_color: Color = Color("#0e6570")
var accent_color: Color = Color("#f2b84b")
var attack_direction: float = 1.0
var score: int = 0
var fouls: int = 0
var players: Array[FootballPlayer] = []

func configure(id: int, name_text: String, jersey_color: Color, stripe_color: Color, direction: float) -> void:
	team_id = id
	display_name = name_text
	primary_color = jersey_color
	accent_color = stripe_color
	attack_direction = direction

func add_player(player: FootballPlayer) -> void:
	players.append(player)
