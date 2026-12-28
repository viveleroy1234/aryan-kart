shader_type spatial;
render_mode unshaded, cull_back, depth_draw_never, shadows_disabled;
uniform float charge = 1.0;
varying vec3 surface;

void vertex() {
	surface = normalize(VERTEX);
}

void fragment() {
	vec3 n = normalize(NORMAL);
	float rim = pow(1.-clamp(dot(n,VIEW),0.,1.),2.);
	float arc = dot(n,normalize(vec3(-.5,.75,.44)));
	float sheen = smoothstep(.91,.995,arc);
	float glint = pow(max(0.,arc),110.);
	float scan = fract(surface.y*.50 + .08*surface.x - TIME*.42);
	float line = 1.-smoothstep(.0,.017,abs(scan-.5));
	float ripple = sin(surface.y*50.+sin(surface.x*8.+TIME*2.)-TIME*4.);
	float low = (1.-smoothstep(0.,1.2,charge))*(.5+.5*sin(TIME*15.));
	ALBEDO = mix(vec3(.015,.28,1.),vec3(.16,.94,1.),min(1.,rim*1.6+line*.58))
		+ vec3(.32*sheen+.65*glint+.08*ripple);
	ALPHA = min(.91,.12+.66*rim+.25*sheen+.32*glint+.16*line+.018*ripple+.10*low);
}
