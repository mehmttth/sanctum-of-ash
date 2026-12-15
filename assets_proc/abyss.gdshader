shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform vec4 haze : source_color=vec4(.208,.218,.352,1.);

void fragment() {
	vec2 uv=UV*4.616;
	float mist=texture(grain,uv+vec2(.0014,.004)*TIME).r;
	float veil=texture(grain,uv*1.683+vec2(.003,-.002)*TIME).r;
	ALBEDO=mix(vec3(.003,.002,.0075),haze.rgb,smoothstep(.12,.986,mist*.616+veil*.384)*.79);
}
