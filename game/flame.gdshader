shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, blend_mix;

float noise2(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = smoothstep(vec2(0.), vec2(1.), fract(p));
	vec4 seed = dot(cell, vec2(13.71, 79.23)) + vec4(0.,13.71,79.23,92.94);
	vec4 n = fract(sin(seed) * 4375.1);
	return mix(mix(n.x,n.y,f.x), mix(n.z,n.w,f.x), f.y);
}

void fragment() {
	vec2 uv = floor(UV * vec2(164.,48.)) / vec2(164.,48.);
	float t = TIME * 3.8;
	vec2 p = vec2(uv.x*7. - t, uv.y*3. + UV2.x);
	float plume = noise2(p) * .64 + noise2(p*2.35 + t*.32) * .26 + noise2(p*5.) * .1;
	float edge = abs(uv.y*2.-1. + .24*(noise2(p*.85)-.5));
	float heat = .92 - edge*.92 + (plume-.5)*1.45 - uv.x*.28;
	float fade = smoothstep(0.,.07,uv.x)*(1.-smoothstep(.85,1.,uv.x));
	vec3 fire = mix(vec3(1.,.045,.012),vec3(1.,.52,.025),smoothstep(.24,.74,heat));
	ALBEDO = mix(fire,vec3(1.,.98,.60),smoothstep(.75,1.15,heat));
	ALPHA = fade * smoothstep(.02,.65,heat) * (.28+.36*plume) * (1.-smoothstep(.78,1.,edge));
}
