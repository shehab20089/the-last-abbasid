extends CanvasLayer
## Player HUD (GDD §17.1) — health and stamina bars, sandbox version.
## Boss bar, interaction prompts, healing charges, and the lock-on marker
## arrive with their features. Hide-out-of-danger polish comes later (§9.2).

@export var player_path: NodePath

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _stamina_bar: ProgressBar = %StaminaBar
@onready var _prompt_label: Label = %PromptLabel

func _ready() -> void:
	var player: PlayerController = get_node_or_null(player_path) as PlayerController
	if player == null:
		push_warning("PlayerHud: player_path not set; bars will not update.")
		return
	player.health.health_changed.connect(_on_health_changed)
	player.stamina.stamina_changed.connect(_on_stamina_changed)
	player.interaction.nearest_changed.connect(_on_nearest_interactable_changed)
	_on_health_changed(player.health.current_health, player.health.max_health)
	_on_stamina_changed(player.stamina.current_stamina, player.stamina.max_stamina)

## Small interaction prompt (§17.1): appears only when relevant (§17.4).
func _on_nearest_interactable_changed(interactable: Area3D) -> void:
	if interactable == null:
		_prompt_label.visible = false
		return
	var prompt: String = "Interact"
	if interactable.has_method("get_prompt"):
		prompt = interactable.get_prompt()
	_prompt_label.text = "[E]  %s" % prompt
	_prompt_label.visible = true

func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current

func _on_stamina_changed(current: float, maximum: float) -> void:
	_stamina_bar.max_value = maximum
	_stamina_bar.value = current
