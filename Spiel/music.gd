extends AudioStreamPlayer

# One player keeps the two scores mutually exclusive. No crossfade on Start.
const MENU="res://audio/letzter_schnitt.wav"
const SHIFT="res://audio/fruehschicht.wav"
const MENU_DB=-5.
const SHIFT_DB=-16.5
const REST=.95
const FADE=1.1
var enabled=true
var muted=false
var paused=false
var shift_time=0.
var at_work=false
var started=false

func cue(work:bool):
	stop()
	started=false
	at_work=work
	shift_time=0.
	stream=AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes(SHIFT if work else MENU))
	if not stream:return
	stream.loop_begin=0
	stream.loop_end=roundi(stream.get_length()*stream.mix_rate)
	stream.loop_mode=AudioStreamWAV.LOOP_FORWARD
	volume_db=-60. if work else MENU_DB
	sync()

func sync():
	if not stream:return
	var silent=not enabled or muted or paused or (at_work and shift_time<REST)
	# Godot reports playing=false while paused. Calling play() then would
	# rewind the music on every return from Pause or unmute.
	if started:
		stream_paused=silent
	elif not silent:
		play()
		started=true

# Leave space for the actual printer. Reading the first letter doesn't use up
# the rest, and switching between the workbench and warehouse keeps the beat.
func advance(dt):
	if not at_work or paused or shift_time>=REST+FADE:return
	var before=shift_time
	shift_time+=dt
	if shift_time<REST:return
	if before<REST:sync()
	volume_linear=db_to_linear(SHIFT_DB)*smoothstep(REST,REST+FADE,shift_time)
