extends CanvasLayer
## Player HUD (GDD §17.1) — health and stamina bars, sandbox version.
## Boss bar, interaction prompts, healing charges, and the lock-on marker
## arrive with their features. Hide-out-of-danger polish comes later (§9.2).

@export var player_path: NodePath

const PIP_FULL_COLOR: Color = Color(0.55, 0.85, 0.5, 0.95)
const PIP_EMPTY_COLOR: Color = Color(0.2, 0.22, 0.2, 0.7)

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _stamina_bar: ProgressBar = %StaminaBar
@onready var _prompt_label: Label = %PromptLabel
@onready var _charge_pips: HBoxContainer = %ChargePips

func _ready() -> void:
	var player: PlayerController = get_node_or_null(player_path) as PlayerController
	if player == null:
		push_warning("PlayerHud: player_path not set; bars will not update.")
		return
	player.health.health_changed.connect(_on_health_changed)
	player.stamina.stamina_changed.connect(_on_stamina_changed)
	player.interaction.nearest_changed.connect(_on_nearest_interactable_changed)
	player.healing.charges_changed.connect(_on_charges_changed)
	_on_health_changed(player.health.current_health, player.health.max_health)
	_on_stamina_changed(player.stamina.current_stamina, player.stamina.max_stamina)
	_on_charges_changed(player.healing.current_charges, player.healing.max_charges)

## Healing charge pips (§17.1).
func _on_charges_changed(current: int, maximum: int) -> void:
	for child: Node in _charge_pips.get_children():
		child.queue_free()
	for i: int in range(maximum):
		var pip: ColorRect = ColorRect.new()
		pip.custom_minimum_size = Vector2(14, 14)
		pip.color = PIP_FULL_COLOR if i < current else PIP_EMPTY_COLOR
		_charge_pips.add_child(pip)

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
