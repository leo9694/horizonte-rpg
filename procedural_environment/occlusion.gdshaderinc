// Centro do personagem em coordenadas globais. W desativa o efeito em câmeras livres.
global uniform vec4 hero_focus;
global uniform vec4 lock_focus;

bool obscures_actor(vec3 point, vec4 focus, vec2 pixel) {
	// Coordenadas de visão. Superfícies atrás do personagem ficam intactas.
	if (focus.w < 0.5 || focus.z >= -0.05 || point.z <= focus.z) return false;
	float depth = point.z / focus.z;
	vec2 delta = point.xy - focus.xy * depth;
	// Abertura maior junto à lente para não deixar a tela inteira coberta.
	vec2 radius = vec2(1.45, 1.85) * depth + vec2(0.58, 0.42) * (1.0-depth);
	float r = length(delta / radius);
	if (r >= 1.0) return false;
	float fade = (1.0 - smoothstep(0.51, 1.0, r)) * smoothstep(0.0, 0.18, point.z-focus.z);
	// O mesmo padrão em todas as camadas impede que paredes sobrepostas fiquem opacas.
	float noise = fract(52.982 * fract(dot(floor(pixel), vec2(0.06711056, 0.00583715))));
	return noise < 0.94 * fade;
}
