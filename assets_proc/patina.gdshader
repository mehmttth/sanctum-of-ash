shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float cut = 20.0;
uniform bool flame = false;
uniform float flash = 0.0;
uniform vec3 hit_tint : source_color = vec3(1.0,0.96,0.85);
uniform float rim = 0.0;
uniform float worn = 0.18;
uniform float gloss = 0.3;
uniform float radiant = 1.0;
uniform vec3 stain : source_color = vec3(1.0);
varying vec3 model_p;
varying vec3 model_n;

void vertex() {
	model_p = VERTEX;
	model_n = NORMAL;
}

void fragment() {
	if (model_p.y>cut) { discard; }
	if (dot(VIEW,NORMAL)<0.) { NORMAL = -NORMAL; }
	vec3 blend = abs(normalize(model_n));
	vec2 uv = (blend.y > 0.65) ? model_p.xz : ((blend.x > blend.z) ? model_p.zy : model_p.xy);
	vec2 cell = floor(uv * 95.0) / 95.0;
	float coarse = texture(grain, cell * 0.16).r;
	float mottles = texture(grain, cell * .73).r;
	float scrape = texture(grain, cell * vec2(2.0,8.0)).r;
	float dirt = smoothstep(0.32,0.6,coarse * 0.65 + mottles * 0.35);
	float weather = (floor(dirt * 4.0)*0.25 - 0.48) * worn + (scrape-0.5)*worn*.27;
	vec3 albedo = COLOR.rgb * (1.0 + weather) * stain * .84;
	float metal = smoothstep(0.064,0.33,albedo.b) * gloss;
	float fresnel = pow(1.0 - clamp(dot(VIEW,NORMAL),0.0,1.0), 4.28);
	float hot = step(0.906,COLOR.r) * (1.0-step(0.244,COLOR.b)) * step(0.068,COLOR.g);
	float chip=mix(1.,smoothstep(.21,.71,mottles),.138*worn);
	albedo*=chip*vec3(1.0,1.0,.958);
	ALBEDO = mix(albedo, hit_tint,flash);
	METALLIC = metal;
	ROUGHNESS = clamp(0.87 - metal * 0.82 + weather*.33,0.28,1.0);
	EMISSION = vec3(0.53,0.59,0.71)*rim*fresnel + flash*hit_tint*1.45 + hot * radiant * albedo * 4.4;
	ALBEDO *= 1.0-hot*.92;
	if (flame) {
		ALBEDO = vec3(.005);
		EMISSION = mix(vec3(1.89,.106,.006),vec3(4.93,2.083,.19),smoothstep(.18,.76,COLOR.g))*radiant;
	}
}
