shader_type spatial;
render_mode unshaded, cull_disabled;
varying vec3 world;
void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
}
void fragment() {
	vec2 p = floor(world.xz*5.)/5.;
	float t = TIME*1.35;
	float ripple = sin(p.x*1.2 - t + 0.8*sin(p.y*0.68+t*0.4)) + sin(p.y*2.7+p.x*0.7-t*1.2);
	float swell = sin(p.x*0.55-t+sin(p.y*0.28));
	vec3 water = mix(vec3(0.13,0.36,0.41),vec3(0.35,0.62,0.65),0.42+0.20*ripple);
	float foam = smoothstep(0.84,1.05,swell+ripple*0.19);
	ALBEDO = mix(water, vec3(0.84,0.95,0.90),foam*(world.y > -0.70 ? 0.95 : 0.38));
}
