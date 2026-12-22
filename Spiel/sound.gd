extends Node
var fx={}
var muted=false:
	set(value):
		muted=value
		if value:chain_stop()
var engine:AudioStreamPlayer
var starter:AudioStreamPlayer
var random=RandomNumberGenerator.new()
var voices=[]
var idx=0
var previous_grain=-1
const REWARD_STEPS=[0,3,5,7,10,12]
func load_sample(key):
	fx[key]=AudioStreamWAV.load_from_buffer(FileAccess.get_file_as_bytes("res://audio/"+key+".wav"))
	assert(fx[key]!=null, key)
func _ready():
	random.seed=720
	for i in 12:
		var s=AudioStreamPlayer.new()
		add_child(s)
		voices.append(s)
	for key in ["fall","land0","land1","land2","land3","reward","receipt","check","miss","stamp","perfect","tear","gulp0","gulp1","gulp2","coaster","sweep"]:load_sample(key)
	for material in 5:
		for variant in 5:load_sample("grain%d_%d"%[material,variant])
	for entry in [["film",0.15],["clip",0.16],["ding",0.52],["motor",0.36],["slash",.36],["air_finish",.54]]:
		var key=entry[0]
		var bytes=PackedByteArray()
		var count=int(22050*entry[1])
		bytes.resize(count*2)
		var prev=0.0
		var filt=0.0
		var crunch=0.0
		for i in count:
			var t=float(i)/22050.0
			var x=float(i)/count
			var raw=random.randf_range(-1,1)
			filt=lerpf(filt,raw,0.29)
			var high=raw-prev
			prev=raw
			if key=="film" and random.randf()<0.01:crunch=random.randf()
			crunch*=0.86
			var v=0.0
			match key:
				"film":v=(high*0.28+0.36*raw)*crunch+raw*0.04*sin(x*PI)
				"clip":v=(raw*0.32+0.3*sin(5840*t))*exp(-98*t)+(raw*0.35+0.26*sin(3200*t))*exp(-109*abs(t-0.048))
				"ding":v=0.24*sin(TAU*659*t)*exp(-9*t)+0.22*sin(TAU*988*t)*exp(-11*abs(t-0.11))+0.136*sin(TAU*1318*t)*exp(-13*abs(t-0.22))
				"air_finish":
					# B5 to E6, with a soft lower octave under the blade's ring.
					var b=TAU*987.77*t
					var u=maxf(0.,t-.09)
					var e=TAU*1318.51*u
					v=(.32*sin(b)+.09*sin(2.01*b))*smoothstep(0.,.004,t)*exp(-17.*t)
					v+=(.29*sin(e)+.19*sin(.5*e)+.065*sin(2.004*e))*smoothstep(0.,.005,u)*exp(-9.8*u)
					v*=1.-smoothstep(.42,.54,t)
				"slash":
					var gust=exp(-106.*(x-.19)*(x-.19))
					var ring=sin(TAU*1700*t)+.47*sin(TAU*2587*t)
					v=gust*(.74*filt+.08*high+.078*sin(TAU*(970.-1000.*t)*t))
					v+=.113*ring*smoothstep(.04,.065,t)*exp(-13.*maxf(0.,t-.065))
				"motor":v=sin(PI*x)*(0.082*sin(TAU*(112+sin(PI*x)*8)*t)+0.09*filt+0.03*raw)
			bytes.encode_s16(i*2,clampi(int(v*minf(1.0,i/18.0)*32764),-32766,32766))
		var snd=AudioStreamWAV.new()
		snd.mix_rate=22050
		snd.format=AudioStreamWAV.FORMAT_16_BITS
		snd.data=bytes
		fx[key]=snd
	starter=chain_voice(false)
	engine=chain_voice(true)

# Ratchet, spring return and an engine loop with an integer number of cycles.
func chain_voice(running):
	var voice=AudioStreamPlayer.new()
	add_child(voice)
	var snd=AudioStreamWAV.new()
	snd.mix_rate=22050
	snd.format=AudioStreamWAV.FORMAT_16_BITS
	var count=22050 if running else 7056
	var samples=PackedByteArray()
	samples.resize(2*count)
	var noise=RandomNumberGenerator.new()
	noise.seed=495
	var low=0.
	for i in count:
		var t=float(i)/22050.
		var n=noise.randf_range(-1.,1.)
		low=lerpf(low,n,.32)
		var v=0.
		if running:
			var a=TAU*116.*t+.37*sin(TAU*8.*t)
			v=.16*sin(a)+.11*sin(2.*a)+.06*sin(4.*a)+.18*low+.025*sin(9.*a)
		else:
			var click=exp(-fmod(39.*t+94.*t*t,1.)*7.)
			v=(.18*low+.57*click*(n-low))*sin(PI*i/count)
			v+=.36*exp(-absf(t-.237)*78.)*sin(TAU*182.*t)
		samples.encode_s16(i*2,clampi(roundi(v*32767.),-32767,32767))
	snd.data=samples
	if running:
		snd.loop_mode=AudioStreamWAV.LOOP_FORWARD
		snd.loop_end=count
	voice.stream=snd
	voice.volume_db=-12. if running else -5.
	return voice

func chain_start():
	if not muted:starter.play()

func chain_run(lifting):
	if muted:return
	engine.pitch_scale=1.19 if lifting else .97
	if not engine.playing:engine.play()

func chain_stop():
	if engine and engine.playing:engine.stop()
	if starter and starter.playing:starter.stop()

func play(key,pitch=1.0,db=-6,tuned=false):
	if muted:return
	idx=(idx+1)%voices.size()
	var s=voices[idx]
	s.stream=fx[key]
	s.pitch_scale=pitch if tuned else pitch*random.randf_range(0.96,1.04)
	s.volume_db=db
	s.play()

func tally(index,correct):
	var pitch=[1.0,1.122462,1.259921,1.498307][index] if correct else 1.0
	play("check" if correct else "miss",pitch,-9.5,true)

func fall(item):
	play("fall",[1.0,1.02,1.0,0.98,1.10,1.05,1.04,1.08,.97,.78,1.08,1.15][item],-6 if item!=6 else -10,true)

func land(item,board):
	var kind=[0,0,0,0,1,2,3,0,0,2,1,3][item]
	var key=[1.0,0.94,1.03,0.89,1.0,1.0,1.0,1.09,.92,.61,.89,1.22][item]
	play("land%d"%kind,key*[1.0,1.1,1.42,.89][board],[-4,-5,-7,-9][kind])

func stroke(tool,item,hard,forward,distance,where,depth):
	var material=[2,3,4,-1,-1,3,2,4][item-4] if item>=4 else -1
	if material<0:material=1 if hard else 0
	# Neighbouring grains overlap. Do not layer two copies of the same take.
	var take=(previous_grain+random.randi_range(1,4))%5
	previous_grain=take
	var speed=smoothstep(0.01,0.49,distance)
	var pitch=[1.0,0.81,1.08][tool]*[1.0,1.06,0.95,0.89,1.0,0.94,1.04,1.16,.96,.72,.84,1.20][item]
	pitch*=lerpf(0.91,1.09,speed)*(1.14 if forward else 0.91)
	var edge=smoothstep(0.20,0.5,absf(where))
	var release=smoothstep(0.92,1.0,depth)
	var gain=lerpf(-14.0,-9.0,speed)-edge*8-release*8
	play("grain%d_%d"%[material,take],pitch,gain-(1 if tool==1 else 0))

func reward(slice_number,automatic,festive=false):
	# Hold the top note for the remainder of this loaf, including motor cuts.
	var semitones=REWARD_STEPS[clampi(slice_number-1,0,REWARD_STEPS.size()-1)]
	var pitch=pow(2.0,semitones/12.0)
	if festive:play("ding",pitch*1.43,-19. if automatic else -15.,true)
	play("reward",pitch,-15 if automatic else -8.5,true)
