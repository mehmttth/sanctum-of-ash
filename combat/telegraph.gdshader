shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.,.085,.055,1.);
uniform float fill : hint_range(0,1) = 0.0;
uniform float spread = 3.141593;
uniform int kind = 0;

float line(float v,float w) {
	float aa=max(.0015,fwidth(v)*.85);
	return 1.-smoothstep(w-aa,w+aa,abs(v));
}
float band(float r,float b,float w) {
	return line(r-b,w);
}
float mark(vec2 p, float count, float offset) {
	float a = atan(p.x,p.y)+offset;
	float t = 6.283185/count;
	float s = mod(a+.5*t,t)-.5*t;
	vec2 u = vec2(sin(s),cos(s))*length(p);
	float d = length(u);
	float tri = line(abs(u.x)*1.82+u.y-.994,.009)*smoothstep(.728,.76,u.y);
	float edge = band(d,.876,.007);
	return max(edge,tri);
}
void fragment() {
	vec2 p=UV*2.-1.;
	float d=length(p);
	float a=atan(p.x,p.y);
	float lum = .0;
	float charge=.0;
	float strokes=.0;
	if(kind==2) {
		float side=abs(p.x);
		float v = (p.y+1.)*.5;
		lum = .079+band(side,.953,.012)*1.342+band(side,.839,.009);
		strokes = line(fract(5.*v-abs(p.x)*.29-fill)-.514,.043)*step(side,.71);
		strokes+=band(abs(p.y),.987,.006);
		charge=.32*step(v,fill);
	} else {
		if(d>1.0) {discard;}
		if(kind==1 && abs(a)>spread) {discard;}
		lum=.038+band(d,.901,.006)*1.2+band(d,.719,.006);
		lum+=.723*mark(p,8.,0.);
		lum+=.79*band(d,.684,.003);
		if(kind==1){
			lum+=line((abs(a)-spread)*d,.006)*1.17;
		}
		float cells = 24.;
		float az = mod(a*3.81972+.5+fill*.77,1.)-.5;
		float glyph = mod(floor(a*3.81972+.5+fill*.77),3.);
		if(d>.746 && d<.849) {
			vec2 q = vec2(az*1.9,(d-.798)*14.0);
			strokes=line(q.x,.066)+line(abs(q.x)+abs(q.y)-.54,.053)*step(.9,glyph);
			strokes+=line(q.y+abs(q.x)*1.7-.42,.079)*step(abs(q.x),.46);
			strokes+=line(q.y-.5,.08)*step(abs(q.x),.34)*step(glyph,.99);
		}
		lum+=.13*band(d,.932,.014);
		charge=.064*step(d,.686*fill)+.322*band(d,fill*.686,.008);
	}
	float flash=smoothstep(.78,1.,fill);
	float ink=lum+charge+strokes*.648;
	ALBEDO=(tint.rgb+vec3(.042,.025,.011)*flash)*ink*(1.09+flash*1.169);
	ALPHA=tint.a;
}
