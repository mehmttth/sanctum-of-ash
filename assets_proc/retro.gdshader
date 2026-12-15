shader_type canvas_item;
render_mode unshaded;
uniform sampler2D frame : hint_screen_texture, repeat_disable, filter_nearest;

float bayer(vec2 p) {
	ivec2 k = ivec2(mod(floor(p),4.0));
	const float pat[16]=float[16](
		0.,8.,2.,10.,12.,4.,14.,6.,3.,11.,1.,9.,15.,7.,13.,5.);
	return (pat[k.y*4+k.x]+.5)/16.;
}

void fragment(){
	vec3 source=textureLod(frame,SCREEN_UV,0.).rgb;
	vec2 q=SCREEN_UV*2.-1.;
	float edge=smoothstep(.25,1.89,dot(q,q));
	float d=bayer(FRAGCOORD.xy);
	vec3 poster=floor(clamp(source,vec3(0.),vec3(1.))*47.+d)/47.;
	vec3 out_color=mix(source,poster,.58);
	out_color*=mix(vec3(1.),vec3(.664,.648,.723),edge);
	COLOR=vec4(out_color,1.);
}
