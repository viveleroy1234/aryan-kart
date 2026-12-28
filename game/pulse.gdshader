shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform float progress = 0.0;

void fragment() {
	// Bow the front near the emitter, straightening it across the road at full range.
	float d = abs(UV.y);
	float radius = length(vec2(UV.x*(1.-d),d));
	float front = 1.-pow(1.-progress,1.8);
	float wave = front-radius;
	float fade = 1.-smoothstep(.76,1.,progress);
	float arc = sin(UV.x*41.+progress*23.)*sin(UV.x*74.-progress*18.)*.008;
	float edge = 1.-smoothstep(.0,.022,abs(wave+arc));
	float trail = 1.-smoothstep(.0,.14,abs(wave-.035));
	float echo = 1.-smoothstep(.0,.013,abs(wave-.115));
	float rays = pow(abs(sin(atan(UV.x,UV.y+.00001)*27.)),14.);
	ALBEDO = mix(vec3(.48,.04,1.),vec3(1.,.23,.85),trail)+vec3(.75,.85,1.)*edge;
	ALPHA = fade*min(1.,edge+.45*echo+trail*(.40+.40*rays));
}
