shader_type spatial;
uniform sampler2D sheet : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform vec2 grid = vec2(4.0, 16.0);
uniform float panel = -1.0;
uniform float energy = 0.0;
uniform bool powered = true;
uniform bool window = false;
uniform bool display = false;
varying vec2 atlas_uv;
void vertex() {
	float tile = panel < 0.0 ? INSTANCE_CUSTOM.x : panel;
	vec2 cell = vec2(mod(tile,grid.x),floor(tile/grid.x));
	atlas_uv = (cell + UV * vec2(.991, .974) + vec2(.0045,.013)) / grid;
}
void fragment() {
	vec3 albedo = texture(sheet, atlas_uv).rgb;
	float strength = powered ? energy : 0.0;
	if (window) {
		float warm = smoothstep(.01,.18,albedo.r - albedo.b);
		strength *= warm;
		if (!powered) { albedo *= 1.0 - warm * .84; }
	}
	ALBEDO = display && !powered ? vec3(.01) : albedo;
	ROUGHNESS = window || display ? .34 : .72;
	METALLIC = window ? .15 : .02;
	EMISSION = albedo * strength;
}
