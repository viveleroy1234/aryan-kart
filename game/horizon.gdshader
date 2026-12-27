shader_type sky;

uniform vec3 zenith : source_color;
uniform vec3 haze : source_color;
uniform vec3 ridge : source_color;
uniform bool night;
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
	if (night) {
		if(hash(vec2(x*1024.0,y*166.0))>0.988){
			col = mix(col,vec3(1.,0.96,0.74),0.88);
		}
	} else {
		vec2 cloud = vec2(x*64.,y*16.);
		float f = noise(cloud)*0.78+noise(cloud*2.)*0.22;
		if (f > 0.59 && y>0.04) {
			col = mix(vec3(0.59,0.79,1.0), vec3(1.0,1.0,0.99),smoothstep(0.56,0.69,f));
		}
		vec3 axis = normalize(vec3(0.0,0.29,-1.0));
		float alignment = dot(EYEDIR,axis);
		if (alignment > 0.97) {
			vec2 p = vec2(EYEDIR.x, dot(EYEDIR,cross(vec3(1.,0.,0.),axis))) * 9.0;
			float radius = length(p);
			float angle = TIME * 0.09817477;
			vec2 uv = mat2(vec2(cos(angle),sin(angle)),vec2(-sin(angle),cos(angle))) * p;
			float ink = texture(solar,uv*0.49+0.5).a;
			col = mix(col,vec3(1.,0.83,0.41),0.42*(1.-smoothstep(1.,2.,radius)));
			vec3 disk = mix(vec3(1.,0.96,0.71),vec3(0.08,0.045,0.02),ink);
			col = mix(col,disk,1.-smoothstep(0.99,1.01,radius));
		}
	}
	float u = x*6.2831853;
	float a = 0.082+0.063*sin(u*13.)+0.032*sin(u*27.)+0.025*sin(u*6.);
	float b = 0.030+0.042*sin(u*8.)+0.018*cos(u*21.);
	if (y < a) {
		col = mix(ridge,haze,0.38+0.21*sin(u*13.+1.2)+0.06*noise(vec2(x*256.,y*6.)));
	}
	if (y < b) {
		col = mix(ridge,haze,0.18+0.12*sin(u*8.+1.8));
	}
	col = mix(haze,col,smoothstep(-0.02,0.055,y));
	COLOR = floor(col*31.+0.5)/31.;
}
