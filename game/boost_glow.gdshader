shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform sampler2D box_face : filter_linear, repeat_disable;
uniform float age = 0.0;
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
	float angle = atan(p.y,p.x+0.00001);
	float radius = length(p);
	float hue = angle + age*2.0 + radius*3.0;
	vec3 rainbow = .52 + .48*cos(hue + vec3(0.,2.094,4.189));
	// A travelling highlight crosses the ink while a thin shockwave expands.
	float beat = .5+.5*sin(age*11.);
	float phase = fract(age*1.32);
	float sweep = 1.-smoothstep(.0,.09,abs(dot(p,vec2(.8,.6))-(phase-.5)*1.12));
	float ring = (1.-smoothstep(.003,.018,abs(radius-(.19+.30*phase))))*(1.-phase);
	float rim = abs(halo-core);

	// Stagger little four-point glints in angular sectors, with no particle nodes.
	float sector = (angle/6.2831853+.5)*16.;
	float seed = fract(floor(sector)*.618034);
	float life = fract(age*1.75+seed);
	vec2 d = abs(vec2((fract(sector)-.5)*.16,radius-(.28+.18*life)));
	float star = max(0.,1.-min(d.x*150.+d.y*24.,d.y*155.+d.x*34.))*sin(life*3.14159);
	float light = core*sweep*.8+rim*.58+star+ring*.52;
	ALBEDO = rainbow*(1.20+.28*beat)+vec3(light);
	float opacity = core*(.46+.10*beat) + halo*.13 + rim*.38 + ring*.52 + star;
	ALPHA = strength*min(.83,opacity);
}
