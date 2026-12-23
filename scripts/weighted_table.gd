class_name WeightedTable

var items: Array[Dictionary]
var weight_sum := 0


func clear():
	items.clear()
	weight_sum = 0


func add_item(item, weight: int):
	if weight <= 0:
		return
	items.append({"item": item, "weight": weight})
	weight_sum += weight


func remove_item(item_to_remove):
	items = items.filter(func(entry): return entry.item != item_to_remove)
	weight_sum = 0
	for entry in items:
		weight_sum += entry.weight


func pick_item(exclude: Array = []):
	var available_weight = weight_sum
	if not exclude.is_empty():
		for entry in items:
			if entry.item in exclude:
				available_weight -= entry.weight
	if available_weight <= 0:
		return null

	var roll = randi_range(1, available_weight)
	for entry in items:
		if entry.item in exclude:
			continue
		roll -= entry.weight
		if roll <= 0:
			return entry.item
	return null
