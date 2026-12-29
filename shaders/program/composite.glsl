// Actualiza el mapa persistente del rastro del jugador (colortex7).
// Región de TRAIL_RES x TRAIL_RES texeles = 32x32 bloques alrededor del jugador,
// direccionada en anillo (toroidal). Canales: r = intensidad, g = altura Y,
// ba = índice de envoltura para descartar datos de otra zona del mundo.
#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"

#ifdef VSH
void main() {
    gl_Position = ftransform();
}
#endif

#ifdef FSH
uniform sampler2D colortex7;

/* RENDERTARGETS: 7 */
layout(location = 0) out vec4 outTrail;

void main() {
    ivec2 fc = ivec2(gl_FragCoord.xy);
    // Se usa la posición del jugador (eyePosition), no la de la cámara: el rastro
    // y las olas siguen al personaje también en tercera persona.
    vec4 prevEye = texelFetch(colortex7, ivec2(TRAIL_RES, 0), 0);
    vec3 prevPos = prevEye.w > 0.5 ? prevEye.xyz : eyePosition;

    // Texel reservado 1: posición del jugador para el siguiente frame
    if (fc.x == TRAIL_RES && fc.y == 0) { outTrail = vec4(eyePosition, 1.0); return; }
    // Texel reservado 2: r = rapidez horizontal suavizada, g = energía de chapuzón
    if (fc.x == TRAIL_RES + 1 && fc.y == 0) {
        vec4 st = texelFetch(colortex7, fc, 0);
        float dt = max(frameTime, 1e-4);
        vec3 vel = (eyePosition - prevPos) / dt;
        bool jump = length(eyePosition - prevPos) > 6.0;    // teletransporte
        float hs = jump ? 0.0 : length(vel.xz);
        float spd = mix(st.r, hs, 1.0 - exp(-dt * 6.0));
        float splash = max(st.g * exp(-dt * 1.2), jump ? 0.0 : smoothstep(3.0, 10.0, -vel.y));
        outTrail = vec4(spd, splash, 0.0, 1.0); return;
    }
    if (fc.x >= TRAIL_RES || fc.y >= TRAIL_RES) { outTrail = vec4(0.0); return; }

    vec3 feet = eyePosition - vec3(0.0, 1.62, 0.0);
    vec3 prevFeet = prevPos - vec3(0.0, 1.62, 0.0);

    // Celda del mundo que representa este texel (la más cercana al jugador)
    ivec2 pc = ivec2(floor(feet.xz * TRAIL_SCALE));
    ivec2 dd = (fc - (pc & (TRAIL_RES - 1))) & (TRAIL_RES - 1);
    dd = ivec2(dd.x >= TRAIL_RES / 2 ? dd.x - TRAIL_RES : dd.x,
               dd.y >= TRAIL_RES / 2 ? dd.y - TRAIL_RES : dd.y);
    ivec2 c = pc + dd;
    vec2 wrapId = mod(floor(vec2(c) / float(TRAIL_RES)), 1024.0);

    vec4 old = texelFetch(colortex7, fc, 0);
    float oldI = (abs(old.b - wrapId.x) < 0.5 && abs(old.a - wrapId.y) < 0.5) ? old.r : 0.0;
    float decay = exp(-max(frameTime, 0.0) * 3.0 / TRAIL_DURATION);
    float kept = oldI * decay;

    // Distancia de la celda al segmento recorrido este frame
    vec2 cellXZ = (vec2(c) + 0.5) / TRAIL_SCALE;
    vec2 a = prevFeet.xz, b = feet.xz, ab = b - a;
    float h = saturate(dot(cellXZ - a, ab) / max(dot(ab, ab), 1e-6));
    float dist = length(cellXZ - a - ab * h);

    float moved = length(eyePosition - prevPos);
    float speed = moved / max(frameTime, 1e-4);
    float act = smoothstep(0.3, 4.5, speed) * step(moved, 6.0);
    float dep = act * smoothstep(TRAIL_RADIUS, TRAIL_RADIUS * 0.2, dist);

    float I = max(kept, dep);
    float y = (dep > 0.01 && dep >= kept) ? feet.y : old.g;
    outTrail = vec4(I, y, wrapId);
}
#endif
