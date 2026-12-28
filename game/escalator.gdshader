shader_type spatial;
render_mode unshaded, cull_disabled;
void fragment() {
	float t = UV.y - TIME * 3.0;
	float step_edge = smoothstep(0.78, 0.90, fract(t));
	float ridge = step(0.54, fract(UV.x * 36.0));
	vec3 base = vec3(0.16,0.19,0.28) + ridge * 0.09 + step_edge * 0.22;
	float arrow = step(0.74, fract((t + abs(UV.x-0.5)*4.0)/5.0));
	float rail = step(0.45, abs(UV.x - 0.5));
	ALBEDO = mix(base, COLOR.rgb, max(arrow,rail));
}
