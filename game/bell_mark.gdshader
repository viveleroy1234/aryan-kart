shader_type spatial;
render_mode unshaded, shadows_disabled;
uniform sampler2D box_face : filter_linear, repeat_disable;

// Only the black ink on the pickup texture has a low red channel.
float ink(vec2 p) {
	return 1.0 - smoothstep(0.20, 0.62, texture(box_face,p).r);
}

void fragment() {
	float fill = ink(UV);
	vec2 edge = vec2(0.023,0.023);
	float upper = max(ink(UV+edge),ink(UV+vec2(-edge.x,edge.y)));
	float lower = max(ink(UV-edge),ink(UV+vec2(edge.x,-edge.y)));
	float rim = max(upper,lower);
	if (max(fill,rim)<0.42) discard;
	vec3 white = mix(vec3(0.76,0.79,0.84),vec3(1.0),upper);
	ALBEDO = mix(white,vec3(0.018,0.018,0.024),fill);
}
