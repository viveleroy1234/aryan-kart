shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D box_face : filter_linear, repeat_disable;
uniform float strength = 0.0;

float mask(vec2 uv) {
	// Only the filled black design has a low red channel.
	return 1.0-smoothstep(0.10,0.65,texture(box_face,uv).r);
}

void fragment() {
	vec2 p = UV - 0.5;
	float core = mask(UV);
	float halo = 0.0;
	for(int i=0;i<8;i++){
		float a = float(i)*0.785398;
		vec2 v = vec2(cos(a),sin(a));
		halo += mask(UV+v*.025)*.085 + mask(UV+v*.060)*.04;
	}
	float hue = atan(p.y,p.x+0.00001) + TIME*2.0 + length(p)*3.0;
	vec3 rainbow = .52 + .48*cos(hue + vec3(0.,2.094,4.189));
	ALBEDO = rainbow*1.35 + vec3(.12*core);
	ALPHA = strength * min(1.,core*.94 + halo*.97);
}
