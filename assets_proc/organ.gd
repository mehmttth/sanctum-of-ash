class_name AshOrgan
extends RefCounted
## Mono 16-bit PCM. Every cue is a short deterministic performance.
const RATE: int = 22050
const LENGTHS: Dictionary = {
	&"sword": .355, &"knives": .217, &"reap": .508, &"axe": .413,
	&"dash": .327, &"impact": .202, &"heavy": .402, &"hurt": .378,
	&"crit": .589, &"clank": .437, &"cast": .776, &"ready": .447,
	&"warn": .569, &"shatter": .515, &"bell": 3.68, &"toll": 4.642,
	&"death": 4.106, &"victory": 5.178, &"hover": .085, &"select": .221,
	&"buy": .664, &"gate": 1.293, &"fire": .631, &"drone": 8.0,
}
const BELLS: Array[StringName] = [&"bell",&"death",&"victory",&"toll"]

static func _bell(t: float, f: float) -> float:
	var a: float = TAU*t*f
	var signal_low: float = sin(a)*.341*exp(-.94*t)+sin(a*.498)*.314*exp(-.61*t)
	var bloom: float = sin(a*1.185)*.221*exp(-1.773*t)+sin(a*1.498)*.174*exp(-1.426*t)
	var lip: float = (sin(a*2.011)+sin(a*2.006))*.116*exp(-1.259*t)+sin(a*2.671)*.139*exp(-2.239*t)
	var crown: float = (sin(a*4.187)+sin(a*5.411)*.44)*.102*exp(-2.953*t)
	return (signal_low+bloom+lip+crown)*(1.0-exp(-781.*t))

static func _metal(t: float, f: float) -> float:
	var a: float = TAU*t*f
	return (.36*sin(a)+.245*sin(a*1.561)+.161*sin(a*2.841))*exp(-14.6*t)

static func _drone(t: float) -> float:
	# All partials and modulation rates complete whole cycles in eight seconds.
	var c: float=TAU*t
	var breath: float=sin(c*.125)
	var organ: float=.214*sin(c*55.+breath*.47)+.115*sin(c*55.25)
	organ+=.146*sin(c*82.5+sin(c*.25)*.66)+.118*sin(c*110.)
	var air: float=.077*sin(c*164.875)+.068*sin(c*220.125)+.065*sin(c*261.625)
	var choir: float=.066*sin(c*329.625+sin(c*.375)*.913)+.046*sin(c*440.25)
	return (organ+air)*(.61+.17*breath)+choir*(.51+.37*sin(.25*c+1.741))

static func make(cue: StringName) -> AudioStreamWAV:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed=hash(cue)
	var seconds: float=LENGTHS[cue]
	var samples: int=roundi(seconds*RATE)
	var bytes: PackedByteArray
	bytes.resize(samples*2)
	var low: float=0.
	var mid: float=0.
	var slow: float=0.
	var sine: float=0.
	var gain: float=.852
	var fundamental: float=123.47
	var center: float=394.
	var speed: float=.0
	if cue in BELLS:
		fundamental={&"toll":73.416,&"death":87.307,&"bell":146.83,&"victory":164.814}[cue]
	if cue in [&"sword",&"knives",&"reap",&"dash",&"axe"]:
		center={&"sword":607.,&"knives":928.,&"reap":401.,&"dash":253.,&"axe":338.}[cue]
	if cue==&"drone":
		gain=.564
	for i: int in samples:
		var t: float=i/float(RATE)
		var u: float=i/float(samples)
		var white: float=rng.randf_range(-1,1)
		low+=.091*(white-low)
		mid+=.47*(white-mid)
		slow+=.021*(white-slow)
		var hiss: float=mid-low
		var value: float=0.
		match cue:
			&"sword",&"knives",&"reap",&"dash",&"axe":
				var attack: float=smoothstep(.0,.193,u)
				var envelope: float=attack*pow(1.-u,2.)*1.494
				speed=center*(1.5-1.29*u)
				sine+=TAU*speed/RATE
				value=(low*1.75+hiss*.581+sin(sine)*.133)*envelope
				if cue==&"knives":
					value+=.548*hiss*exp(-1911.*pow(t-.12,2.))
				elif cue==&"reap":
					value+=.351*_metal(t,612.)+sin(sine*.241)*envelope*.319
				elif cue==&"sword":
					value+=.297*_metal(t,872.)
				elif cue==&"dash":
					value+=sin(sine*.354)*.391*envelope+slow*.533*(1.-u)
			&"impact",&"heavy",&"crit",&"hurt",&"clank":
				var weight: float=53. if cue in [&"heavy",&"hurt"] else 84.
				var hammer: float=sin(TAU*(weight*t+1.736*(1.-exp(-41.*t))))
				value=(hammer*.72+low*.681)*exp(-19.*t)+white*.437*exp(-67.*t)
				if cue in [&"clank",&"crit"]:
					value+=_metal(t,747. if cue==&"clank" else 1177.)
				if cue==&"crit":
					value+=.387*sin(1143.*TAU*t)*exp(-6.*t)
				if cue==&"hurt":
					value+=(sin(92.*TAU*t)+slow*1.577)*.33*exp(-6.74*t)
			&"ready",&"cast",&"buy":
				var tone: float=1318.51 if cue==&"ready" else 739.99
				value=.377*_metal(t,tone)+sin(tone*t*TAU)*.282*exp(-4.8*t)
				if cue!=&"ready":
					var second: float=maxf(.0,t-.087)
					value+=.354*_metal(second,tone*1.498)
					value+=.228*sin(second*tone*1.498*TAU)*exp(-5.36*second)
					if cue==&"cast":
						value+=low*.942*exp(-9.*t)
						value+=sin((156.*t+622.*t*t)*TAU)*.167*exp(-8.*t)
			&"warn":
				var phase: float=TAU*(89.*t+58.*t*t)
				value=(sin(phase)+.493*sin(phase*1.039)+.221*sin(phase*3.))*sin(PI*u)*.212+slow*.203
			&"shatter":
				value=(hiss*.821+low*.537)*exp(-7.2*t)
				for j: int in 5:
					var chip: float=maxf(0,t-.044*j)
					value+=.213*_metal(chip,643.+j*317.)
			&"hover",&"select":
				value=low*.682*exp(-48.*t)+.36*_metal(t,473. if cue==&"select" else 723.)
				if cue==&"select":
					value+=.31*sin(143.*t*TAU)*exp(-26.*t)
			&"fire":
				value=(slow*1.521+low*.362+sin(t*TAU*81.)*.179)*sqrt(1.-u)
			&"gate":
				value=(slow*1.723+.133*sin(t*TAU*54.))*sin(PI*u)
				value+=.581*_metal(t,151.)+.394*_metal(maxf(0,t-.384),124.)
			&"bell",&"death",&"victory",&"toll":
				value=_bell(t,fundamental)+.363*low*exp(-14.*t)
				value+=.256*_bell(maxf(0,t-.139),fundamental*1.001)
				if cue==&"death":
					value+=.667*_bell(maxf(0,t-.877),65.41)
				elif cue==&"victory":
					value+=.611*_bell(maxf(0,t-.631),246.94)+.446*_bell(maxf(0,t-1.216),329.63)
			&"drone":
				value=_drone(t)
		if cue!=&"drone":
			value*=smoothstep(0.,.00176,t)*smoothstep(0.,minf(.227,seconds*.258),seconds-t)
		bytes.encode_s16(i*2,roundi(tanh(value*gain)*32760.))
	var clip: AudioStreamWAV=AudioStreamWAV.new()
	clip.format=AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate=RATE
	clip.stereo=false
	clip.data=bytes
	if cue==&"drone":
		clip.loop_begin=0
		clip.loop_end=samples
		clip.loop_mode=AudioStreamWAV.LOOP_FORWARD
	return clip
