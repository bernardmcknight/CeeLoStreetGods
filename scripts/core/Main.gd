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

@onready var dice_roll_sound: AudioStreamPlayer3D = $DiceRollSound
@onready var dice_land_sound: AudioStreamPlayer3D = $DiceLandSound
@onready var win_sound: AudioStreamPlayer3D = $WinSound
@onready var lose_sound: AudioStreamPlayer3D = $LoseSound
@onready var button_click_sound: AudioStreamPlayer = $ButtonClickSound

var results: Array[int] = []

var swipe_started: bool = false
var swipe_start_position: Vector2 = Vector2.ZERO
var shake_ready: bool = true

const MIN_SWIPE_DISTANCE: float = 80.0
const MAX_SWIPE_DISTANCE: float = 500.0

const SHAKE_THRESHOLD: float = 18.0
const SHAKE_COOLDOWN: float = 1.0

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
	bet_label.text = "BET: " + format_money(game_manager.current_bet)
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
	play_button_click()
	
	if game_manager.game_state == GameManager.GameState.PLACE_BET:
		game_manager.start_round()
		
		increase_bet_button.disabled = true
		decrease_bet_button.disabled = true
		roll_button.disabled = true
		
		begin_bank_turn()
		return
		
	if game_manager.game_state == GameManager.GameState.PLAYER_ROLL:
		roll_button.disabled = true
		start_roll(1.0)
		
func _on_increase_bet_pressed() -> void:
	play_button_click()
	game_manager.increase_bet()
	update_money_labels()
	
func _on_decrease_bet_pressed() -> void:
	play_button_click()
	game_manager.decrease_bet()	
	update_money_labels()
	
func _on_all_in_pressed() -> void:
	play_button_click()
	game_manager.set_all_in()
	update_money_labels()
	
func _on_new_game_pressed() -> void:
	play_button_click()
	game_manager.reset_game()
	
	round_history.clear()
	history_label.text = "ROUND HISTORY"
	
	
	new_game_button.visible = false
	
	update_money_labels()
	show_betting_screen()
	
func start_roll(throw_power: float = 1.0) -> void:
	results.clear()
	roll_button.disabled = true
	
	if game_manager.current_turn == GameManager.Turn.BANK:
		result_label.text = "Bank rolling..."
	else:
		result_label.text = "Player rolling..."
		
	dice_roll_sound.play()
		
	die1.roll(throw_power)
	die2.roll(throw_power)
	die3.roll(throw_power)
	
func _on_die_roll_finished(result: int) -> void:
	results.append(result)
	
	if results.size() < 3:
		return
		
	dice_land_sound.play()
		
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
			var payout: String = format_money(game_manager.locked_bet)
			var old_bank_balance: int = game_manager.bank_balance
			var old_player_balance: int = game_manager.player_balance
			
			game_manager.pay_bank()
			lose_sound.play()
			
			animate_balance_labels(
				old_bank_balance,
				old_player_balance
			)
			
			end_round("BANK WINS " + payout)
			
		GameManager.Action.PLAYER_WINS:
			var payout: String = format_money(game_manager.locked_bet)
			var old_bank_balance: int = game_manager.bank_balance
			var old_player_balance: int = game_manager.player_balance
			
			game_manager.pay_player()
			win_sound.play()
			
			animate_balance_labels(
				old_bank_balance,
				old_player_balance
			)
			
			end_round("PLAYER WINS " + payout)
			
		GameManager.Action.PLAYER_TAKES_BANK:
			var payout: String = format_money(game_manager.locked_bet)
			var old_bank_balance: int = game_manager.bank_balance
			var old_player_balance: int = game_manager.player_balance
			
			game_manager.pay_player()
			win_sound.play()
			animate_balance_labels(
				old_bank_balance,
				old_player_balance
			)
			
			end_round("PLAYER WINS" +  payout +" - TAKES THE BANK!" + payout)
			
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
	
	
	await get_tree().create_timer(4.0).timeout
	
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
	
func play_button_click() -> void:
	button_click_sound.play()
	
func animate_balance_labels(
	old_bank_balance: int,
	old_player_balance: int
) -> void:
	
	var final_bank_balance: int = game_manager.bank_balance
	var final_player_balance: int = game_manager.player_balance
	
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	
	tween.tween_method(
		Callable(self, "_update_bank_money_animation"),
		float(old_bank_balance),
		float(final_bank_balance),
		2.0
	)
	
	tween.tween_method(
		Callable(self, "_update_player_money_animation"),
		float(old_player_balance),
		float(final_player_balance),
		2.0
	)
	
func _update_bank_money_animation(value: float) -> void:
	bank_money_label.text = format_money(roundi(value))
	
func _update_player_money_animation(value: float) -> void:
	player_money_label.text = format_money(roundi(value))
	
func _input(event: InputEvent) -> void:
	if game_manager.game_state != GameManager.GameState.PLAYER_ROLL:
		swipe_started = false
		return
		
	if event is InputEventScreenTouch:
		handle_touch_swipe(event)
		
	elif event is InputEventMouseButton:
		handle_mouse_swipe(event)
	
func handle_touch_swipe(event: InputEventScreenTouch) -> void:
	if event.pressed:
		swipe_started = true
		swipe_start_position = event.position
	else:
		if not swipe_started:
			return
			
		swipe_started = false
		attempt_swipe_throw(swipe_start_position, event.position)
		
func handle_mouse_swipe(event: InputEventMouseButton) -> void:
	if event.button_index != MOUSE_BUTTON_LEFT:
		return
		
	if event.pressed:
		swipe_started = true
		swipe_start_position = event.position
	else:
		if not swipe_started:
			return
			
		swipe_started = false
		attempt_swipe_throw(swipe_start_position, event.position)
		
func attempt_swipe_throw(
	start_position: Vector2,
	end_position: Vector2
) -> void:
	var swipe_vector: Vector2 = start_position - end_position
	var swipe_distance: float = swipe_vector.length()
	
	if swipe_distance < MIN_SWIPE_DISTANCE:
		result_label.text = "Swipe farther to throw"
		return
		
	#Require and upward swipe
	if swipe_vector.y <= 0.0:
		result_label.text = "Swipe upward to throw"
		return
		
	var throw_power: float = remap(
		swipe_distance,
		MIN_SWIPE_DISTANCE,
		MAX_SWIPE_DISTANCE,
		0.75,
		1.35
	)
	
	throw_power = clamp(throw_power, 0.75, 1.35)
	
	start_roll(throw_power)

func _process(_delta: float) -> void:
	if game_manager.game_state != GameManager.GameState.PLAYER_ROLL:
		return
		
	if not shake_ready:
		return
		
	var acceleration: Vector3 = Input.get_accelerometer()
	
	if acceleration.length() >= SHAKE_THRESHOLD:
		perform_shake_roll(acceleration.length())
		
func perform_shake_roll(shake_strength: float) -> void:
	if not shake_ready:
		return
		
	if game_manager.game_state != GameManager.GameState.PLAYER_ROLL:
		return
		
	shake_ready = false
	roll_button.disabled = true
	
	var throw_power: float = remap(
		shake_strength,
		SHAKE_THRESHOLD,
		35.0,
		0.85,
		1.35
	)
	
	throw_power = clamp(throw_power, 0.85, 1.35)
	
	start_roll(throw_power)
	
	await get_tree().create_timer(SHAKE_COOLDOWN).timeout
	shake_ready = true

	
