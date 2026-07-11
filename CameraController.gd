extends Camera2D

# ── Configurações de movimento ──
@export var move_speed: float = 600.0

# ── Configurações de zoom ──
@export var zoom_speed: float = 0.1
@export var min_zoom: float = 0.5
@export var max_zoom: float = 2.0

var shake_intensity: float = 0.0

# Zoom alvo separado do atual para permitir interpolação suave
var _target_zoom: float = 1.0
var _zoom_tween: Tween

func _ready() -> void:
	GlobalEvents.camera_shake.connect(_on_camera_shake)
	_target_zoom = zoom.x

func _on_camera_shake(intensity: float) -> void:
	shake_intensity = max(shake_intensity, intensity)

func _process(delta: float) -> void:
	# Velocidade inversamente proporcional ao zoom para manter sensação consistente
	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var effective_speed = move_speed / zoom.x
	
	var target_pos = position + input_dir * effective_speed * delta
	
	if shake_intensity > 0:
		offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * shake_intensity
		shake_intensity = lerp(shake_intensity, 0.0, 10.0 * delta)
		if shake_intensity < 0.1:
			shake_intensity = 0.0
			offset = Vector2.ZERO
	
	position = target_pos

func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			_adjust_zoom(1.0 + zoom_speed)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_adjust_zoom(1.0 - zoom_speed)

# Tween suave evita zoom brusco e melhora a sensação de controle
func _adjust_zoom(factor: float) -> void:
	_target_zoom = clamp(_target_zoom * factor, min_zoom, max_zoom)

	# Cancela tween anterior para não acumular animações
	if _zoom_tween and _zoom_tween.is_valid():
		_zoom_tween.kill()

	_zoom_tween = create_tween()
	_zoom_tween.set_ease(Tween.EASE_OUT)
	_zoom_tween.set_trans(Tween.TRANS_SINE)
	_zoom_tween.tween_property(self, "zoom", Vector2(_target_zoom, _target_zoom), 0.15)
