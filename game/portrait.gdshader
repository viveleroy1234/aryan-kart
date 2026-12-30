shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D portrait : source_color, filter_nearest, repeat_disable;
uniform vec3 skin : source_color;
uniform vec4 crop;
uniform vec2 framing;
uniform bool restore_sepia = false;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	vec3 n = normalize(local);
	vec2 p = vec2(-n.x, (framing.x - n.y) * framing.y);
	// Stay just inside the elliptical alpha cutout at the silhouette.
	p /= max(1.0, length(p) / 0.948);
	vec2 uv = clamp(p * 0.5 + 0.5, vec2(0.012), vec2(0.988));
	vec4 photo = texture(portrait, crop.xy + uv * crop.zw);
	if (restore_sepia) {
		float value = dot(photo.rgb,vec3(0.299,0.587,0.114));
		photo.rgb = skin * smoothstep(0.025,0.60,value);
	}
	float feather = smoothstep(-0.2, 0.015, -n.z);
	float shade = 0.89 + 0.11 * dot(n, normalize(vec3(0.2,0.6,-0.8)));
	ALBEDO = mix(skin, photo.rgb, feather * photo.a) * shade;
}
