extends CanvasLayer
## Player HUD (GDD §17.1) — health and stamina bars, healing pips, the
## interaction prompt, short narrative subtitle lines (§6.5), and the brief
## objective banner ("shown briefly, not permanently dominating the
## screen"). Boss bar and lock-on marker arrive with their features.

@export var player_path: NodePath

const PIP_FULL_COLOR: Color = Color(0.55, 0.85, 0.5, 0.95)
const PIP_EMPTY_COLOR: Color = Color(0.2, 0.22, 0.2, 0.7)
const OBJECTIVE_SECONDS: float = 5.0
const SUBTITLE_MIN_SECONDS: float = 2.4
const SUBTITLE_PER_CHAR_SECONDS: float = 0.045

@onready var _health_bar: ProgressBar = %HealthBar
@onready var _stamina_bar: ProgressBar = %StaminaBar
@onready var _prompt_label: Label = %PromptLabel
@onready var _charge_pips: HBoxContainer = %ChargePips
@onready var _subtitle_label: Label = %SubtitleLabel
@onready var _objective_label: Label = %ObjectiveLabel
@onready var _boss_box: VBoxContainer = %BossBox
@onready var _boss_name: Label = %BossName
@onready var _boss_bar: ProgressBar = %BossBar

var _boss_health: HealthComponent = null

## Generation counters cancel a running sequence when a newer push arrives.
var _subtitle_generation: int = 0
var _objective_generation: int = 0
var _subtitle_base_font_size: int = 16

func _ready() -> void:
	add_to_group(&"narrative_ui")
	_subtitle_base_font_size = _subtitle_label.get_theme_font_size(&"font_size")
	_apply_subtitle_settings()
	GameSettings.settings_changed.connect(_apply_subtitle_settings)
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

## Narrative subtitle lines (§6.5): one at a time, timed by line length.
func show_narrative_lines(lines: PackedStringArray) -> void:
	_subtitle_generation += 1
	_run_subtitles(lines, _subtitle_generation)

func _run_subtitles(lines: PackedStringArray, generation: int) -> void:
	# Timing runs even with subtitles off (§17.3/§18) so narrative pacing is
	# identical; only the display is suppressed.
	for line: String in lines:
		if generation != _subtitle_generation:
			return
		if GameSettings.subtitles_enabled:
			_subtitle_label.text = tr(line)
			_subtitle_label.visible = true
		var seconds: float = maxf(SUBTITLE_MIN_SECONDS, line.length() * SUBTITLE_PER_CHAR_SECONDS)
		await get_tree().create_timer(seconds).timeout
	if generation == _subtitle_generation:
		_subtitle_label.visible = false

## Subtitle accessibility settings (§17.3, §18): on/off + size scale,
## applied live whenever settings change.
func _apply_subtitle_settings() -> void:
	_subtitle_label.add_theme_font_size_override(&"font_size",
			roundi(_subtitle_base_font_size * GameSettings.subtitle_scale))
	if not GameSettings.subtitles_enabled:
		_subtitle_label.visible = false

## Objective banner (§17.1): shown briefly on change, then hidden.
func show_objective(text: String) -> void:
	_objective_generation += 1
	var generation: int = _objective_generation
	_objective_label.text = "%s  %s" % [tr("Objective:"), tr(text)]
	_objective_label.visible = true
	await get_tree().create_timer(OBJECTIVE_SECONDS).timeout
	if generation == _objective_generation:
		_objective_label.visible = false

## Boss health bar (§17.1: shown only while a boss encounter is active).
func show_boss_bar(display_name: String, boss_health: HealthComponent) -> void:
	hide_boss_bar()
	_boss_health = boss_health
	_boss_name.text = tr(display_name)
	_boss_bar.max_value = boss_health.max_health
	_boss_bar.value = boss_health.current_health
	boss_health.health_changed.connect(_on_boss_health_changed)
	_boss_box.visible = true

func hide_boss_bar() -> void:
	if _boss_health != null and is_instance_valid(_boss_health) \
			and _boss_health.health_changed.is_connected(_on_boss_health_changed):
		_boss_health.health_changed.disconnect(_on_boss_health_changed)
	_boss_health = null
	_boss_box.visible = false

func _on_boss_health_changed(current: float, maximum: float) -> void:
	_boss_bar.max_value = maximum
	_boss_bar.value = current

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
	_prompt_label.text = "[E]  %s" % tr(prompt)
	_prompt_label.visible = true

func _on_health_changed(current: float, maximum: float) -> void:
	_health_bar.max_value = maximum
	_health_bar.value = current

func _on_stamina_changed(current: float, maximum: float) -> void:
	_stamina_bar.max_value = maximum
	_stamina_bar.value = current
