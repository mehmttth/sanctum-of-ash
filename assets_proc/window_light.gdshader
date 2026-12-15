shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
uniform float crimson = 0.0;

vec2 seed(vec2 p){
	return fract(sin(vec2(dot(p,vec2(127.1,311.7)),dot(p,vec2(269.5,183.3)))) * 43758.5453);
}

vec3 projection(vec2 uv){
	float x=abs(uv.x-.5)*2.;
	float y=uv.y;
	float apex=.586+.411*sqrt(max(0.,1.-pow(x,1.611)));
	float edge=smoothstep(.0,.032,y)*smoothstep(.0,.042,apex-y)*(1.-smoothstep(.934,1.,x));
	vec2 p=uv*vec2(7.2,13.8);
	float nearest=7.;
	float second=8.;
	vec2 chosen=vec2(0.);
	for(int i=-1;i<=1;i++){
		for(int j=-1;j<=1;j++){
			vec2 cell=floor(p)+vec2(float(i),float(j));
			vec2 rnd=seed(cell);
			float d=length(cell+mix(vec2(.5),rnd,.83)-p);
			if (d<nearest){second=nearest; nearest=d; chosen=rnd;}
			else {second=min(second,d);}
		}
	}
	vec3 tint=mix(vec3(.144,.285,.58),vec3(.468,.631,.967),chosen.x);
	tint=mix(tint,vec3(.47,.21,.515),.82*step(.715,chosen.y));
	tint=mix(tint,vec3(.63,.411,.214),.63*step(.906,chosen.x));
	tint*=mix(.55,1.,smoothstep(.03,.201,second-nearest));
	float panel=abs(fract(uv.x*3.)-.5)*2.;
	float lancet=.568+.169*sqrt(max(0.,1.-pow(panel,1.31)));
	float tracer=1.-smoothstep(.013,.047,abs(y-lancet));
	float rose=abs(length(vec2((uv.x-.5)*2.,(y-.836)*2.1))-.147);
	float frame=1.-smoothstep(.036,.089,abs(x-.333));
	frame*=1.-smoothstep(.56,.624,y);
	float rail=1.-smoothstep(.007,.021,min(abs(y-.229),abs(y-.469)));
	float lead=max(max(frame,tracer),max(1.-smoothstep(.017,.048,rose),rail));
	return tint*edge*(1.-lead*.836);
}

void fragment(){
	vec2 uv=UV;
	float shimmer=sin(uv.y*23.2+uv.x*30.36)*.002;
	vec3 stained=projection(uv+vec2(shimmer,0));
	float feather=smoothstep(0.,.182,uv.x)*smoothstep(0.,.182,1.-uv.x);
	float a=.75+.237*cos(uv.y*4.767-1.973);
	vec3 px=mix(stained,vec3(stained.b,.047*stained.g,.071*stained.r),crimson);
	ALBEDO=px*.721;
	ALPHA=.491*a*mix(.497,1.,feather);
}
