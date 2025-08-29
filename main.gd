extends Control

var storylets = []
var progression = 0
var danger = 0
var stats = { "corps": 1, "esprit": 0, "coeur": 1 }

@onready var label_text = $UiGlobal/TextHistory
@onready var choices_container = $UiGlobal/choice
@onready var overlay = $Overlay

func _ready():
	load_storylets()
	fade_in()
	show_next_storylet()

func load_storylets():
	var file = FileAccess.open("res://data/storylets.json", FileAccess.READ)
	if file:
		var data = JSON.parse_string(file.get_as_text())
		if typeof(data) == TYPE_DICTIONARY:
			storylets = data.get("storylets", [])

func fade_in():
	overlay.modulate.a = 1
	var tween = create_tween()
	tween.tween_property(overlay, "modulate:a", 0.4, 1.0)

func fade_out(callback: Callable):
	var tween = create_tween()
	tween.tween_property(overlay, "modulate:a", 1.0, 0.5)
	tween.tween_callback(callback)

func show_next_storylet():
	# Filtrer les storylets
	var available = []
	for s in storylets:
		if s.has("condition"):
			var cond = s["condition"]
			if cond.has("progression_min") and progression < cond["progression_min"]:
				continue
			if cond.has("progression_max") and progression > cond["progression_max"]:
				continue
			if cond.has("danger_min") and danger < cond["danger_min"]:
				continue
			if cond.has("danger_max") and danger > cond["danger_max"]:
				continue
		available.append(s)

	if available.is_empty():
		label_text.text = "Plus d'événements disponibles."
		return

	var story = available[randi() % available.size()]
	display_storylet(story)

func display_storylet(story):
	label_text.text = ""
	queue_free_children(choices_container)

	# Animation du texte
	animate_text(story["text"])

	# Ajouter les choix
	if story.has("choices"):
		await get_tree().create_timer(0.5).timeout
		for choice in story["choices"]:
			var btn = Button.new()
			btn.text = choice["label"]
			btn.custom_minimum_size = Vector2(0, 50)
			btn.add_theme_font_override("font", preload("res://ui/PPNeueBit-Bold.ttf"))
			btn.connect("pressed", Callable(self, "_on_choice_pressed").bind(choice))
			choices_container.add_child(btn)
	else:
		var btn = Button.new()
		btn.text = "Continuer"
		btn.connect("pressed", Callable(self, "show_next_storylet"))
		choices_container.add_child(btn)

func animate_text(text: String):
	var i = 0
	while i < text.length():
		label_text.text += text[i]
		i += 1
		await get_tree().create_timer(0.02).timeout

func _on_choice_pressed(choice):
	fade_out(func():
		if choice.has("effects"):
			for k in choice["effects"]:
				match k:
					"progression": progression += choice["effects"][k]
					"danger": danger += choice["effects"][k]
			show_next_storylet()

		elif choice.has("stat"):
			var result = roll_pbtA(stats[choice["stat"]])
			match result:
				"success":
					progression += 1
					label_text.text = "Succès complet."
				"partial":
					progression += 1
					danger += 1
					label_text.text = "Succès mitigé."
				"fail":
					danger += 2
					label_text.text = "Échec."
			await get_tree().create_timer(1.5).timeout
			show_next_storylet()
	)

func roll_pbtA(stat_mod: int) -> String:
	var total = randi_range(1, 6) + randi_range(1, 6) + stat_mod
	if total >= 10:
		return "success"
	elif total >= 7:
		return "partial"
	else:
		return "fail"

func queue_free_children(container):
	for child in container.get_children():
		child.queue_free()
