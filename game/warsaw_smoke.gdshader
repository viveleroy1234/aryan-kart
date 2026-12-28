shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://warsaw_flash.gdshaderinc"

float hash2(vec2 p){
	return fract(sin(dot(p,vec2(43.2,61.7)))*1573.1);
}
float cloud(vec2 p){
	vec2 i=floor(p);
	vec2 f=smoothstep(vec2(0.),vec2(1.),fract(p));
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),f.x),
		mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),f.x),f.y);
}
void vertex(){
	vec3 center = (VIEW_MATRIX*MODEL_MATRIX)[3].xyz;
	POSITION = PROJECTION_MATRIX*vec4(center+VERTEX,1.);
}
void fragment(){
	vec2 p = vec2(UV.x-0.5,0.93-UV.y);
	float t = TIME + phase*8.;
	float h = max(0.,p.y);
	float offset = h*(0.21+0.07*sin(6.*h-t*0.72));
	vec2 uv = vec2(p.x-offset,p.y-t*0.085)+phase;
	float n = cloud(uv*8.)*0.68+cloud(uv*19.)*0.32;
	float d = abs(p.x-offset+0.09*(n-0.5));
	float width = 0.085+h*0.36;
	float smoke = (1.-smoothstep(0.,width,d))*smoothstep(0.09,0.72,n);
	smoke *= smoothstep(-0.02,0.055,p.y)*(1.-smoothstep(0.44,0.92,h));
	float pulse = flare(TIME);
	float radius = length(vec2(p.x,p.y*1.35));
	float glow = (1.-smoothstep(0.,0.19+pulse*0.21,radius))*pulse;
	float tongues = cloud(vec2(p.x*48.,p.y*13.-t*3.));
	float heat = 0.075+0.12*tongues+0.075*pulse-d-abs(p.y)*0.8;
	float flame = smoothstep(0.0,0.075,heat);
	vec3 soot = mix(vec3(0.07,0.065,0.07),vec3(0.28,0.27,0.25),n);
	vec3 fire = mix(vec3(0.97,0.19,0.015),vec3(1.,0.91,0.42),smoothstep(0.035,0.155,heat+glow*0.18));
	ALBEDO = mix(soot,fire,min(1.,flame*1.4+glow*1.7));
	ALPHA = clamp(smoke*0.92+glow+flame,0.,1.)*smoothstep(0.,0.065,min(UV.x,1.-UV.x));
}
