shader_type spatial;
render_mode cull_disabled, unshaded, blend_add, depth_draw_never, shadows_disabled, skip_vertex_transform;
uniform bool drifting=false;
uniform vec3 hue : source_color = vec3(1.,.348,.057);
varying float brightness;
varying float warm;

void vertex(){
	vec4 seed=INSTANCE_CUSTOM;
	float t=TIME*(.29+seed.x*.54)+seed.y*8.41;
	float f=fract(t);
	vec3 center=(MODEL_MATRIX*vec4(0.,0.,0.,1.)).xyz;
	float a=seed.z*6.28318+f*3.36;
	if(drifting){
		float u=fract(TIME*.079+seed.y);
		center+=vec3(.971*sin(TIME*.57+a),2.8-u*3.812,.56*cos(TIME*.421+a));
		brightness=smoothstep(.0,.168,u)*smoothstep(.0,.172,1.-u)*.289;
	}else{
		float radius=(.118+seed.w*.271)+f*f*(.143+.48*seed.x);
		center+=vec3(sin(a+f)*radius,f*(1.315+seed.w*1.957),cos(a)*radius);
		brightness=smoothstep(.0,.135,f)*smoothstep(.0,.335,1.-f)*(.72+.214*sin(t*30.))*1.7;
	}
	vec3 eye=(VIEW_MATRIX*vec4(center,1.)).xyz;
	vec3 v=VERTEX*(.521+.88*seed.z);
	if(drifting) { v.y*=.439; }
	v.x+=v.y*.394*sin(a);
	VERTEX=eye+v;
	warm=seed.w;
}
void fragment(){
	ALBEDO=hue*mix(1.62,3.026,warm)+vec3(1.,.618,.21)*warm*warm;
	ALPHA=brightness;
}
