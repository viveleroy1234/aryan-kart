shader_type sky;

uniform vec3 zenith : source_color;
uniform vec3 haze : source_color;
uniform vec3 ridge : source_color;
uniform bool night;
uniform bool downtown;
uniform bool hollow;
uniform bool polar;
uniform bool overcast;
uniform sampler2D solar : filter_linear, repeat_disable;

float hash(vec2 p) {
	return fract(sin(dot(mod(p,vec2(64.0,128.0)),vec2(127.1,311.7)))*4375.5453);
}
float noise(vec2 p) {
	vec2 f=fract(p);
	f=f*f*(3.0-2.0*f);
	vec2 a=floor(p);
	return mix(mix(hash(a),hash(a+vec2(1,0)),f.x),
		mix(hash(a+vec2(0,1)),hash(a+1.0),f.x),f.y);
}
void sky(){
	float x = floor(SKY_COORDS.x*1024.0)/1024.0;
	float y = floor(EYEDIR.y*166.0)/166.0;
	float t = clamp(y*3.1,0.0,1.0);
	vec3 col = mix(haze,zenith,sqrt(t));
	if (overcast) {
		vec2 wind = vec2(x*32.0+TIME*0.036,y*8.0);
		col += (noise(wind)+noise(wind*2.0)*0.45-0.8)*0.13;
	} else if (polar) {
		float ribbon = 0.32+0.07*sin(x*37.)+0.035*sin(x*91.);
		float rays = noise(vec2(x*340.0,TIME*0.15));
		float curtain = smoothstep(ribbon-0.01,ribbon+0.035,y)*(1.-smoothstep(ribbon+0.04,ribbon+0.3,y));
		col = mix(col,vec3(0.59,1.,0.93),curtain*rays*0.64);
		vec3 sunset = normalize(vec3(0.,0.105,-1.));
		float glow = max(dot(EYEDIR,sunset),0.);
		col = mix(col,vec3(1.,0.49,0.34),pow(glow,18.)*0.78);
		col = mix(col,vec3(1.,0.94,0.67),smoothstep(0.9978,0.9983,glow));
	} else if (night) {
		if(hash(vec2(x*1024.0,y*166.0))>0.988){
			col = mix(col,vec3(1.,0.96,0.74),0.88);
		}
	} else {
		vec2 cloud = vec2(x*64.,y*16.);
		float f = noise(cloud)*0.78+noise(cloud*2.)*0.22;
		if (f > 0.59 && y>0.04) {
			col = mix(vec3(0.59,0.79,1.0), vec3(1.0,1.0,0.99),smoothstep(0.56,0.69,f));
		}
	}
	vec3 axis = normalize(downtown ? vec3(1.,0.43,0.) : vec3(0.0,0.29,-1.0));
	if (!overcast && !hollow && dot(EYEDIR,axis) > 0.97) {
		vec3 right = downtown ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
		vec2 p = vec2(dot(EYEDIR,right), dot(EYEDIR,cross(right,axis))) * 6.0;
		float angle = TIME * 0.09817477;
		vec2 uv = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * p;
		if (max(abs(uv.x),abs(uv.y)) <= 1.0) {
			float ink = texture(solar,uv*0.5+0.5).a;
			vec3 tint = (night || polar) ? vec3(1.,0.93,0.67) : vec3(0.08,0.045,0.02);
			col = mix(col,tint,0.75*ink);
		}
	}
	float u = x*6.2831853;
	float a = 0.082+0.063*sin(u*13.)+0.032*sin(u*27.)+0.025*sin(u*6.);
	float b = 0.030+0.042*sin(u*8.)+0.018*cos(u*21.);
	if (polar) {
		float coast = smoothstep(0.04,0.48,abs(EYEDIR.x));
		a = coast*(a+0.07*abs(sin(29.*u))+0.031*abs(sin(64.*u)));
		b *= 0.38;
	}
	if (y < a) {
		col = mix(ridge,haze,0.38+0.21*sin(u*13.+1.2)+0.06*noise(vec2(x*256.,y*6.)));
		if (polar && y>0.67*a+0.02*sin(u*43.)) {
			col = mix(vec3(0.69,0.75,0.94),vec3(1.,0.9,0.84),0.5+0.5*sin(58.*u));
		}
	}
	if (y < b) {
		col = mix(ridge,haze,0.18+0.12*sin(u*8.+1.8));
	}
	col = mix(haze,col,smoothstep(-0.02,0.055,y));
	if (hollow && POSITION.y < -30.) {
		vec2 uv = floor(EYEDIR.xz*360.)/360.;
		float trees = noise(uv*16.)*0.52 + noise(uv*55.)*0.35 + noise(uv*134.)*0.25;
		float rim = abs(y-0.42) + (trees-0.47)*0.45;
		vec3 mist = mix(vec3(1.,0.87,0.42),vec3(0.06,0.69,0.66),smoothstep(0.,0.46,y));
		vec3 leaf = mix(vec3(0.013,0.14,0.11),vec3(0.55,0.86,0.15),trees*trees);
		col = mix(mist,leaf,smoothstep(0.14,0.36,rim));
		float core = max(0.,dot(EYEDIR,normalize(vec3(0.9,0.32,0.42))));
		col = mix(col,vec3(1.,0.64,0.12),pow(core,22.0));
		col = mix(col,vec3(1.,1.,0.74),smoothstep(0.988,0.99,core));
	}
	COLOR = floor(col*31.+0.5)/31.;
}
