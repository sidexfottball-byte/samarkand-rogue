extends AudioStreamPlayer

var last_seen := 0
var strength := 0.0

func _ready() -> void:
    var track := preload("res://samarkand_sunset/dusk.ogg").duplicate() as AudioStreamOggVorbis
    track.loop = true
    stream = track
    if AudioServer.get_bus_index("Sounds") >= 0:
        bus = "Sounds"
    volume_db = -70.0
    last_seen = Time.get_ticks_msec()
    play()

func tick() -> void:
    last_seen = Time.get_ticks_msec()
    if is_inside_tree() and not playing:
        play()

func _process(delta: float) -> void:
    var on_title := Time.get_ticks_msec() - last_seen < 180
    strength = move_toward(strength, 1.0 if on_title else 0.0, delta * (1.45 if on_title else 2.4))
    volume_db = -4.5 + linear_to_db(maxf(strength, 0.0003))
    if strength <= 0.0 and playing:
        stop()
