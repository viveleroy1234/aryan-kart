shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float surge = 0.0;

void fragment() {
	// Interleaved tongues of hot gas run from the nozzle to a ragged tip.
	float d = floor(UV.x*64.0)/64.0;
	float y = floor((UV.y-.5)*40.0)/20.0;
	float t = TIME*23.0+UV2.x;
	float eddy = sin(d*12.-t+sin(d*9.-t*.6))*.10 + sin(d*26.-t*1.6)*.055;
	float radius = abs(y+eddy*(d+.18));
	float flicker = sin(y*11.+t*.42+d*4.)*.11 + sin(y*25.-t)*.06;
	float width = (.56+.34*sin(d*3.14))*(1.-d)+flicker*d;
	float heat = 1.-radius/(max(.02,width))-.41*d;
	float core = smoothstep(.34,.88,heat);
	vec3 orange = mix(vec3(1.,.09,.008),vec3(1.,.86,.09),smoothstep(.0,.48,heat));
	vec3 blue = mix(vec3(.21,.14,1.),vec3(.04,.89,1.),smoothstep(.0,.50,heat));
	ALBEDO = mix(mix(orange,blue,surge),vec3(1.,1.,.96),core);
	ALPHA = (smoothstep(-.35,.33,heat)*.83+.18*(1.-smoothstep(.0,.48,radius-width)))*(1.-smoothstep(.75,1.,d));
}
