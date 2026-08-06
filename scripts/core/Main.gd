extends Node3D

const RuleEngine = preload("res://scripts/game/RuleEngine.gd")

@onready var die1: RigidBody3D = $Die1
@onready var die2: RigidBody3D = $Die2
@onready var die3: RigidBody3D = $Die3

@onready var game_manager: GameManager = $GameManager

@onready var bank_money_label: Label = $UI/BankMoneyLabel
@onready var player_money_label: Label = $UI/PlayerMoneyLabel
@onready var bet_label: Label = $UI/BetLabel
@onready var increase_bet_button: Button = $UI/IncreaseBetButton
@onready var decrease_bet_button: Button = $UI/DecreaseBetButton
@onready var all_in_button: Button = $UI/AllInButton
@onready var new_game_button: Button = $UI/NewGameButton
@onready var roll_button: Button = $UI/RollButton
@onready var turn_label: Label = $UI/ResultLabel
@onready var result_label: Label = $UI/TurnLabel
@onready var point_label: Label = $UI/PointLabel
@onready var history_label: Label = $UI/HistoryLabel

var results: Array[int] = []

var round_history: Array[String] = []


func _ready() -> void:
	increase_bet_button.pressed.connect(_on_increase_bet_pressed)
	decrease_bet_button.pressed.connect(_on_decrease_bet_pressed)
	all_in_button.pressed.connect(_on_all_in_pressed)
	roll_button.pressed.connect(_on_roll_button_pressed)
	new_game_button.pressed.connect(_on_new_game_pressed)
	new_game_button.visible = false
	
	die1.roll_finished.connect(_on_die_roll_finished)
	die2.roll_finished.connect(_on_die_roll_finished)
	die3.roll_finished.connect(_on_die_roll_finished)
	
	game_manager.prepare_betting()
	show_betting_screen()
	update_money_labels()
	
func show_betting_screen() -> void:
	turn_label.text = "PLACE YOUR BET"
	result_label.text = "Adjust the bet, then press ROLL"
	point_label.text = ""
	
	roll_button.text = "ROLL"
	roll_button.disabled = false
	
	increase_bet_button.disabled = false
	decrease_bet_button.disabled = false
	all_in_button.disabled = false
	new_game_button.visible = false
	
func begin_bank_turn() -> void:
	
	turn_label.text = "BANK TURN"
	result_label.text = "Bank is preparing to roll..."
	point_label.text = ""
	
	bet_label.text = "LOCKED BET: " + format_money(game_manager.locked_bet)
	
	roll_button.disabled = true
	increase_bet_button.disabled = true
	decrease_bet_button.disabled = true
	all_in_button.disabled = true
	
	await get_tree().create_timer(1.0).timeout
	start_roll()
	
func begin_player_turn() -> void:
	turn_label.text = "PLAYER TURN"
	point_label.text = (
		"Bank point: " 
		+ str(game_manager.bank_point)
		+ " - Press Roll"
	)
	
	roll_button.disabled = false
	
	
func _on_roll_button_pressed() -> void:
	if game_manager.game_state == GameManager.GameState.PLACE_BET:
		game_manager.start_round()
		
		increase_bet_button.disabled = true
		decrease_bet_button.disabled = true
		roll_button.disabled = true
		
		begin_bank_turn()
		return
		
	if game_manager.game_state == GameManager.GameState.PLAYER_ROLL:
		roll_button.disabled = true
		start_roll()
		
func _on_increase_bet_pressed() -> void:
	game_manager.increase_bet()
	update_money_labels()
	
func _on_decrease_bet_pressed() -> void:
	game_manager.decrease_bet()	
	update_money_labels()
	
func _on_all_in_pressed() -> void:
	game_manager.set_all_in()
	update_money_labels()
	
func _on_new_game_pressed() -> void:
	game_manager.reset_game()
	
	round_history.clear()
	history_label.text = "ROUND HISTORY"
	
	
	new_game_button.visible = false
	
	update_money_labels()
	show_betting_screen()
	
func start_roll() -> void:
	results.clear()
	roll_button.disabled = true
	
	if game_manager.current_turn == GameManager.Turn.BANK:
		result_label.text = "Bank rolling..."
	else:
		result_label.text = "Player rolling..."
		
	die1.roll()
	die2.roll()
	die3.roll()
	
func _on_die_roll_finished(result: int) -> void:
	results.append(result)
	
	if results.size() < 3:
		return
		
	results.sort()
		
	var roll_data: Dictionary = RuleEngine.evaluate_roll(results)
	var roller_name: String = "BANK"
	
	if game_manager.current_turn == GameManager.Turn.PLAYER:
		roller_name = "PLAYER"
		
	add_history_entry(
		roller_name
		+ " rolled "
		+ get_dice_text()
		+ " - "
		+ str(roll_data["name"])
	)
	result_label.text = str(roll_data["name"])
		
	var action: GameManager.Action = game_manager.resolve_roll(roll_data)
	handle_action(action)
			
			
func handle_action(action: GameManager.Action) -> void:
	match action:
		GameManager.Action.BANK_ROLL_AGAIN:
			result_label.text = "Bank: Roll Again"
			
			await get_tree().create_timer(2.0).timeout
			start_roll()
			
		GameManager.Action.PLAYER_ROLL_AGAIN:
			result_label.text = "Roll Again - Press ROLL"
			roll_button.disabled = false
			
		GameManager.Action.START_PLAYER_TURN:
			begin_player_turn()
			
		GameManager.Action.BANK_WINS:
			game_manager.pay_bank()
			end_round("BANK WINS!")
			
		GameManager.Action.PLAYER_WINS:
			game_manager.pay_player()
			end_round("PLAYER WINS!")
			
		GameManager.Action.PLAYER_TAKES_BANK:
			game_manager.pay_player()
			end_round("PLAYER WINS - TAKES THE BANK!")
			
		GameManager.Action.PUSH:
			handle_push()
			
func handle_push() -> void:
	turn_label.text = "PUSH"
	result_label.text = "Bank rolls again"
	point_label.text = ""
	roll_button.disabled = true
	
	await get_tree().create_timer(2.0).timeout
	begin_bank_turn()
	
func end_round(message: String) -> void:
	turn_label.text = "ROUND OVER"
	result_label.text = message
	point_label.text = ""
	roll_button.disabled = true
	increase_bet_button.disabled = true
	decrease_bet_button.disabled = true
	all_in_button.disabled = true
	update_money_labels()
	
	await get_tree().create_timer(2.0).timeout
	
	if game_manager.has_game_ended():
		show_game_over()
		return
	
	game_manager.prepare_betting()
	show_betting_screen()
	
func show_game_over() -> void:
	turn_label.text = "GAME OVER"
	point_label.text = ""
	
	roll_button.disabled = true
	increase_bet_button.disabled = true
	decrease_bet_button.disabled =true
	all_in_button.disabled = true
	
	new_game_button.visible = true
	
	if game_manager.player_balance <= 0:
		result_label.text = "BANK TOOK EVERYTHING!"
	else:
		result_label.text = "PLAYER BROKE THE BANK!"
	
func update_money_labels() -> void:
	bank_money_label.text = format_money(game_manager.bank_balance)
	player_money_label.text = format_money(game_manager.player_balance)
	bet_label.text = "BET: " + format_money(game_manager.current_bet)
	
func format_money(amount: int) -> String:
	var number_text: String = str(amount)
	var formatted: String = ""
	var digit_count: int = 0
	
	for index in range(number_text.length() - 1, -1, -1):
		if digit_count > 0 and digit_count % 3 == 0:
			formatted = ","	+ formatted
			
		formatted = number_text[index] + formatted
		digit_count += 1
		
	return "$" + formatted
	
func add_history_entry(entry: String) -> void:
	round_history.push_front(entry)
	
	if round_history.size() > 8:
		round_history.pop_back()
		
	history_label.text = "ROUND HISTORY\n\n" + "\n\n".join(round_history)
	
func get_dice_text() -> String:
	return(
		str(results[0])
		+ "-"
		+ str(results[1])
		+ "-"
		+ str(results[2])
	)
	

	
