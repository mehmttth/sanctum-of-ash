shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_add, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 1.0;
uniform float fade = 1.0;
uniform int kind = 0;

void fragment() {
	vec2 q = UV*2.0-1.0;
	float a=1.0;
	if(kind == 1) {
		a=pow(max(0.,1.-length(q)),2.2);
	} else if (kind == 2) {
		float f = smoothstep(0.0,.23,UV.x) * (1.0-smoothstep(.77,1.,UV.x));
		a=f*pow(max(0.,1.-UV.y),1.36)*smoothstep(.0,.066,UV.y);
		a*=.79+.12*sin(62.*UV.x)+.09*sin(39.*UV.x);
	} else if (kind == 3) {
		a=pow(max(0.,1.-abs(q.y)),1.7)*sin(UV.x*3.14159);
	}
	ALBEDO = tint.rgb * energy;
	ALPHA = a * tint.a * fade;
}
