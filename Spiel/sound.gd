extends Node
var fx={}
var muted=false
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
	for entry in [["film",0.15],["clip",0.16],["ding",0.52],["motor",0.36]]:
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
				"motor":v=sin(PI*x)*(0.082*sin(TAU*(112+sin(PI*x)*8)*t)+0.09*filt+0.03*raw)
			bytes.encode_s16(i*2,clampi(int(v*minf(1.0,i/18.0)*32764),-32766,32766))
		var snd=AudioStreamWAV.new()
		snd.mix_rate=22050
		snd.format=AudioStreamWAV.FORMAT_16_BITS
		snd.data=bytes
		fx[key]=snd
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
	play("fall",[1.0,1.02,1.0,0.98,1.10,1.05,1.04,1.08,.97][item],-6 if item!=6 else -10,true)

func land(item,board):
	var kind=item-3 if item in [4,5,6] else 0
	var key=[1.0,0.94,1.03,0.89,1.0,1.0,1.0,1.09,.92][item]
	play("land%d"%kind,key*[1.0,0.87,1.16,1.27,1.42,1.1][board],[-4,-5,-7,-9][kind])

func stroke(tool,item,hard,forward,distance,where,depth):
	var material=item-2 if item in [4,5,6] else (1 if hard else 0)
	# Neighbouring grains overlap. Do not layer two copies of the same take.
	var take=(previous_grain+random.randi_range(1,4))%5
	previous_grain=take
	var speed=smoothstep(0.01,0.49,distance)
	var pitch=[1.0,0.81,1.14][tool]*[1.0,1.06,0.95,0.89,1.0,0.94,1.04,1.16,.96][item]
	pitch*=lerpf(0.91,1.09,speed)*(1.14 if forward else 0.91)
	var edge=smoothstep(0.20,0.5,absf(where))
	var release=smoothstep(0.92,1.0,depth)
	var gain=lerpf(-14.0,-9.0,speed)-edge*8-release*8
	play("grain%d_%d"%[material,take],pitch,gain-(1 if tool==1 else 0))

func reward(slice_number,automatic):
	# Hold the top note for the remainder of this loaf, including motor cuts.
	var semitones=REWARD_STEPS[clampi(slice_number-1,0,REWARD_STEPS.size()-1)]
	play("reward",pow(2.0,semitones/12.0),-15 if automatic else -8.5,true)
