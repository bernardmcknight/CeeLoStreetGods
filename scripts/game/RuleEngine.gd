extends RefCounted

static func evaluate_roll(dice: Array[int]) -> Dictionary:
	var d: Array[int] = dice.duplicate()
	d.sort()
	
	#4-5-6
	if d == [4, 5, 6]:
		return {
			"name": "Bank Roll!",
			"type": "instant_win",
			"point": 0
		}
		
		
		
	#1-2-3
	if d == [1, 2, 3]:
		return {
			"name": "Ace Out!",
			"type": "instant_loss",
			"point": 0
		}
		
	#Trips
	if d[0] == d[1] and d[1] == d[2]:
		return{
			"name": "Trips " + str(d[0]),
			"type": "instant_win",
			"point": 0
		}
		
	#find the single die beside the pair
	var point: int = 0
	
	if d[0] == d[1]:
		point = d[2]
		
	elif d[1] == d[2]:
		point = d[0]
		
	else:
		return {
			"name": "\nRoll Again",
			"type": "roll_again",
			"point": 0
		}
		
	match point:
		1:
			return {
				"name": "Acey!",
				"type": "instant_loss",
				"point": 1
			} 
		2:
			return {
				"name": "Deuce!",
				"type": "point",
				"point": 2
			} 
		3:
			return {
				"name": "Tracy!",
				"type": "point",
				"point": 3
			} 
		4:
			return {
				"name": "Box!",
				"type": "point",
				"point": 4
			}  
		5:
			return {
				"name": "Fever!",
				"type": "point",
				"point": 5
			} 
		6:
			return {
				"name": "Head Crack!",
				"type": "instant_win",
				"point": 6
			} 
			
	return {
		"name": "Unknown Roll",
		"type": "unknown",
		"point": 0
	} 
