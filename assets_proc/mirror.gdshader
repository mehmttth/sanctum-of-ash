shader_type spatial;
render_mode unshaded,cull_disabled;
void fragment(){
	vec2 v=UV*2.-1.;
	float r=length(v);
	float angle=atan(v.x,v.y);
	float p=sin(r*24.0+sin(4.*angle+TIME*.721)*1.63-TIME*2.);
	float f=pow(max(0.,1.-r),.8);
	vec3 c=mix(vec3(.017,.018,.091),vec3(.158,.436,.579),f);
	c+=vec3(.149,.074,.221)*smoothstep(.237,1.,p)*f;
	c+=vec3(.141,.434,.84)*pow(r,6.);
	c+=vec3(.284,.518,.558)*exp(-48.*abs(abs(v.x)*1.741+abs(v.y)*1.38-.79));
	c+=vec3(.61,.764,.723)*exp(-48.*abs(abs(v.x)*1.678+abs(v.y)*1.34-.33));
	ALBEDO=c;
}
