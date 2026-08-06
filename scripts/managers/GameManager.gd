
class_name GameManager
extends Node

enum Turn {
	BANK,
	PLAYER
}

enum GameState {
	PLACE_BET,
	BANK_ROLL,
	PLAYER_ROLL,
	ROUND_OVER
}

enum Action {
	BANK_ROLL_AGAIN,
	PLAYER_ROLL_AGAIN,
	START_PLAYER_TURN,
	BANK_WINS,
	PLAYER_WINS,
	PLAYER_TAKES_BANK,
	PUSH
}

const MINIMUM_BET: int = 10_000
const BET_INCREMENT: int = 10_000

var current_turn := Turn.BANK
var game_state: GameState = GameState.PLACE_BET

var bank_point: int = 0

var bank_balance: int = 10_000_000
var player_balance: int = 10_000_000
var current_bet: int = MINIMUM_BET
var locked_bet: int = 0

func prepare_betting() -> void:
	game_state = GameState.PLACE_BET
	current_turn = Turn.BANK
	bank_point = 0
	
	var maximum_bet: int = get_maximum_bet()
	
	if current_bet > maximum_bet:
		current_bet = maximum_bet

func start_round() -> void:
	game_state = GameState.BANK_ROLL
	current_turn = Turn.BANK
	bank_point = 0
	
	locked_bet = current_bet
	
func resolve_roll(roll_data: Dictionary) -> Action:
	if current_turn == Turn.BANK:
		return resolve_bank_roll(roll_data)
		
	return resolve_player_roll(roll_data)
	
func resolve_bank_roll(roll_data: Dictionary) -> Action:
	var roll_type: String = roll_data["type"]
	
	if roll_type == "roll_again":
		return Action.BANK_ROLL_AGAIN
		
	if roll_type == "instant_win":
		game_state = GameState.ROUND_OVER
		return Action.BANK_WINS
		
	if roll_type == "instant_loss":
		game_state = GameState.ROUND_OVER
		return Action.PLAYER_WINS
		
	if roll_type == "point":
		bank_point = int(roll_data["point"])
		current_turn = Turn.PLAYER
		game_state = GameState.PLAYER_ROLL
		return Action.START_PLAYER_TURN
		
	return Action.BANK_ROLL_AGAIN
	
func resolve_player_roll(roll_data: Dictionary) -> Action:
	var roll_type: String = roll_data["type"]
	var roll_name: String = roll_data["name"]
	
	if roll_type == "roll_again":
		return Action.PLAYER_ROLL_AGAIN
		
	if roll_name == "Bank Roll!":
		game_state = GameState.ROUND_OVER
		return Action.PLAYER_TAKES_BANK
		
	if roll_type == "instant_win":
		game_state = GameState.ROUND_OVER
		return Action.PLAYER_WINS
		
	if roll_type == "instant_loss":
		game_state = GameState.ROUND_OVER
		return Action.BANK_WINS
		
	if roll_type == "point":
		var player_point: int = int(roll_data["point"])
		
		if player_point > bank_point:
			game_state = GameState.ROUND_OVER
			return Action.PLAYER_WINS
			
		if player_point < bank_point:
			game_state = GameState.ROUND_OVER
			return Action.BANK_WINS
			
		
		current_turn = Turn.BANK
		game_state = GameState.BANK_ROLL
		bank_point = 0
		return Action.PUSH
		
	return Action.PLAYER_ROLL_AGAIN
	
func increase_bet() -> void:
	if game_state != GameState.PLACE_BET:
		return
		
	var new_bet: int = current_bet + BET_INCREMENT
	
	if new_bet <= get_maximum_bet():
		current_bet = new_bet
	
	
func decrease_bet() -> void:
	if game_state != GameState.PLACE_BET:
		return
		
	if current_bet > MINIMUM_BET:
		current_bet -= BET_INCREMENT
		
func set_all_in() -> void:
	if game_state != GameState.PLACE_BET:
		return
		
	current_bet = get_maximum_bet()
	
func get_maximum_bet() -> int:
	return min(bank_balance, player_balance)
	
	
func pay_bank() -> void:
	var payment: int = min(locked_bet, player_balance)
	
	player_balance -= payment
	bank_balance += payment
	
func pay_player() -> void:
	var payment: int = min(locked_bet, bank_balance)
	
	bank_balance -= payment
	player_balance += payment
	
func has_game_ended() -> bool:
	return bank_balance <= 0 or player_balance <= 0
	
func reset_game() -> void:
	bank_balance = 10_000_000
	player_balance = 10_000_000
	current_bet = MINIMUM_BET
	locked_bet = 0
	
	prepare_betting()
	
