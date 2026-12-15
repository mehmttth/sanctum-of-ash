shader_type spatial;
render_mode unshaded, cull_disabled;

uniform float crimson = 0.0;
uniform float power = 2.5;
varying vec2 coord;

vec2 hash(vec2 p) {
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)))) * 43758.5453);
}

void vertex() {
	coord = UV;
}

void fragment() {
	vec2 p = coord*vec2(7.2,13.8);
	float near = 9.0;
	float second = 10.0;
	vec2 which = vec2(0.0);
	for(int x=-1; x<=1; x++) {
		for (int y=-1; y<=1; y++){
			vec2 id = floor(p)+vec2(float(x),float(y));
			vec2 rnd = hash(id);
			float dist = length(id + mix(vec2(.5),rnd,.83)-p);
			if(dist < near) { second=near; near=dist; which=rnd; }
			else {second=min(second,dist);}
		}
	}
	vec3 light = mix(vec3(.16,.34,.69),vec3(.45,.64,.94),which.x);
	light = mix(light,vec3(.59,.29,.65),step(.72,which.y)*.8);
	light = mix(light,vec3(.87,.54,.22),step(.902,which.x));
	float c = abs(coord.x-.5);
	float jewel = abs(c*1.75+abs(coord.y-.46)-.33);
	float line = min(jewel,abs(c*1.75+abs(coord.y-.46)-.29));
	light *= mix(.12,1.0,smoothstep(.012,.068,second-near));
	light *= mix(.16,1.,smoothstep(.002,.011,line));
	light *= mix(.5,1.,smoothstep(.0,.17,min(.5-c,coord.y)));
	ALBEDO = mix(light,vec3(light.b,light.r*.125,.041),crimson)*power;
}
