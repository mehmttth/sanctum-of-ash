shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never, depth_test_disabled, shadows_disabled;
uniform sampler2D depths : hint_depth_texture, repeat_disable, filter_nearest;
uniform vec4 tint : source_color = vec4(1.,.092,.045,1.0);
uniform float phase = 0.0;
uniform float ribbon = 0.0;

void fragment() {
	float u=UV.x;
	float v=UV.y;
	float edge = (1.-smoothstep(.81,1.,v))*smoothstep(.09,.63,v);
	float stroke = smoothstep(.66,.76,v)*(1.-smoothstep(.82,.94,v));
	float hot = smoothstep(.68,.764,v)*(1.-smoothstep(.79,.86,v));
	float tip=smoothstep(-.015,.29,u)*(1.-smoothstep(.88,1.,u));
	float open=1.-smoothstep(.0,.16, u-phase*3.25-.115);
	float end=1.-smoothstep(.478,1.0,phase);
	float sweep=smoothstep(-.3,.17,u-phase*1.33+.62);
	vec3 light=tint.rgb*(edge*1.768+stroke*1.562);
	light+=mix(vec3(2.12,.63,.151),vec3(1.43,1.87,2.01),tint.b)*hot*(1.-ribbon);
	// Keep the hot edge visible when the swing passes through a nearby target.
	vec4 surface=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,texture(depths,SCREEN_UV).r,1.);
	float gap=surface.z/surface.w-VERTEX.z;
	float coverage=(1.-smoothstep(1.85,2.75,gap))*mix(1.,.47+stroke*.35,smoothstep(.02,.57,gap));
	ALBEDO=light;
	ALPHA=open*end*tip*sweep*(1.-ribbon*.61)*coverage;
}
