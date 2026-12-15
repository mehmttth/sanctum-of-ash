extends Node

const MIXER: StringName = &"Ash SFX"
const AMBIENCE: StringName = &"Ash Ambience"
const SLOTS: int = 15
const QUIET: Array[StringName] = [&"hover",&"ready",&"warn"]
var clips: Dictionary = {}
var voices: Array[AudioStreamPlayer] = []
var room_tone: AudioStreamPlayer
var next: int = 0
var bell_index: int = 0
var played: Dictionary = {}
var tick: float = 0.
var random: RandomNumberGenerator = RandomNumberGenerator.new()
var retiring: bool=false

func _ready() -> void:
	random.randomize()
	for label: StringName in [MIXER,AMBIENCE]:
		if AudioServer.get_bus_index(label)==-1:
			AudioServer.add_bus()
			var id: int=AudioServer.bus_count-1
			AudioServer.set_bus_name(id,label)
			AudioServer.set_bus_send(id,&"Master")
	var reverb: AudioEffectReverb=AudioEffectReverb.new()
	reverb.room_size=.81
	reverb.damping=.63
	reverb.wet=.19
	reverb.dry=.964
	reverb.predelay_msec=31.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(MIXER),reverb)
	for i: int in SLOTS+2:
		var voice: AudioStreamPlayer=AudioStreamPlayer.new()
		add_child(voice)
		voice.bus=MIXER
		voices.append(voice)
	room_tone=AudioStreamPlayer.new()
	add_child(room_tone)
	room_tone.bus=AMBIENCE
	room_tone.volume_db=-10.5
	apply_settings()
	EventBus.sound.connect(play)
	EventBus.settings_changed.connect(apply_settings)
	for cue: StringName in AshOrgan.LENGTHS:
		clips[cue]=AshOrgan.make(cue)
	room_tone.stream=clips[&"drone"]
	if DisplayServer.get_name()!="headless":
		room_tone.play()

func _process(dt: float) -> void:
	tick+=dt

func apply_settings() -> void:
	var config: Dictionary=SaveManager.settings
	_level(&"Master",float(config.master))
	_level(MIXER,float(config.sfx))
	_level(AMBIENCE,float(config.ambience))

func _level(bus: StringName, value: float) -> void:
	var id: int=AudioServer.get_bus_index(bus)
	AudioServer.set_bus_mute(id,value<=.001)
	AudioServer.set_bus_volume_db(id,linear_to_db(maxf(value,.001)))

func play(cue: StringName) -> void:
	if retiring or not clips.has(cue) or cue==&"drone":
		return
	var bell: bool=cue in AshOrgan.BELLS
	var gap: float=.143 if cue==&"warn" else (.051 if not bell else .437)
	if tick-float(played.get(cue,-2.))<gap:
		return
	played[cue]=tick
	var voice: AudioStreamPlayer
	if bell:
		voice=voices[SLOTS+bell_index]
		bell_index=1-bell_index
	else:
		voice=voices[next]
		next=(next+1)%SLOTS
	voice.stream=clips[cue]
	var detune: float=.012 if bell else .054
	voice.pitch_scale=random.randf_range(1.-detune,1.+detune)
	voice.volume_db=-11.3 if cue in QUIET else (-5.9 if bell else -7.1)
	if DisplayServer.get_name()!="headless":
		voice.play()

func silence() -> void:
	retiring=true
	if room_tone:
		room_tone.stop()
		room_tone.stream=null
	for voice: AudioStreamPlayer in voices:
		voice.stop()
		voice.stream=null

func drain() -> void:
	silence()
	# The mixer runs on its own wall clock, even under --fixed-fps.
	if DisplayServer.get_name()!="headless":
		var stop_at: int=Time.get_ticks_msec()+206
		while Time.get_ticks_msec()<stop_at:
			await get_tree().process_frame
	for i: int in 3:
		await get_tree().process_frame

func _exit_tree() -> void:
	silence()
