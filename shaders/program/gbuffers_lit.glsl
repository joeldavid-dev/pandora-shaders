// Programa genérico: entidades, mano, partículas, block entities, emisivos.
// Variantes por #define: ENTITIES, PARTICLES, EMISSIVE, WEATHER, BASIC
#include "/lib/settings.glsl"
#include "/lib/uniforms.glsl"
#include "/lib/common.glsl"

// =====================================================================
#ifdef VSH
// =====================================================================
out vec2 texcoord;
out vec2 lmcoord;
out vec4 glcolor;
out vec3 playerPos;
out vec3 normalW;
out vec3 shadowClip;

void main() {
    texcoord = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lmcoord  = (gl_TextureMatrix[1] * gl_MultiTexCoord1).xy;
    lmcoord  = clamp(lmcoord * 33.05 / 32.0 - 1.05 / 32.0, 0.0, 1.0);
    glcolor  = gl_Color;
    vec4 viewPos = gl_ModelViewMatrix * gl_Vertex;
    playerPos = (gbufferModelViewInverse * viewPos).xyz;
    normalW = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    gl_Position = gl_ProjectionMatrix * viewPos;

    vec3 sp = playerPos + normalW * (0.05 + length(playerPos) * 0.0016);
    shadowClip = (shadowProjection * (shadowModelView * vec4(sp, 1.0))).xyz;
}
#endif

// =====================================================================
#ifdef FSH
// =====================================================================
uniform sampler2D gtexture;

in vec2 texcoord;
in vec2 lmcoord;
in vec4 glcolor;
in vec3 playerPos;
in vec3 normalW;
in vec3 shadowClip;

#include "/lib/lighting.glsl"
#include "/lib/shadows.glsl"
#include "/lib/material.glsl"

#ifdef ENTITIES
uniform int entityId;
#define ID_HOSTILE 30001
#define ID_ARROW   30002
#define ID_AXOLOTL 30020

// Fuego sobre una entidad (flechas en llamas, mobs ardiendo): píxeles naranja-amarillo muy brillantes
float fireMask(vec3 c) {
    float mx = max(c.r, max(c.g, c.b));
    return smoothstep(0.80, 0.95, c.r) * smoothstep(0.30, 0.45, c.g) * smoothstep(0.45, 0.25, c.b)
         * smoothstep(0.85, 0.97, mx) * step(c.g, c.r);
}

bool isHostileId(int id) { return id == ID_HOSTILE || (id >= 30010 && id <= 30014); }

// Color "neón" de la propia textura: el tono del píxel llevado a brillo máximo y más saturado
vec3 neonOf(vec3 alb) {
    vec3 neon = alb / max(max(alb.r, max(alb.g, alb.b)), 0.03);
    return max(mix(vec3(luma(neon)), neon, 1.4), 0.0);
}

float glowAmount(vec2 lm, vec3 sunDirW) {
    #if defined DIM_NETHER || defined DIM_END
    return 1.0;
    #else
    return max(nightFactor(sunDirW), GLOW_IN_CAVES * (1.0 - lm.y));
    #endif
}

// Partes claras y saturadas de la textura (ojos, marcas, branquias)
float brightParts(vec3 albSrgb) {
    float mx = max(albSrgb.r, max(albSrgb.g, albSrgb.b));
    float mn = min(albSrgb.r, min(albSrgb.g, albSrgb.b));
    float sat = (mx - mn) / (mx + 1e-3);
    return smoothstep(0.5, 0.9, mx) * smoothstep(0.2, 0.5, sat) + smoothstep(0.8, 0.98, mx) * 0.5;
}

// Mobs hostiles: brillan con el color de su propia textura (creeper verde, ojos rojos de
// araña, túnica morada de bruja...). Las partes claras brillan más; el borde da el halo.
vec3 hostileGlow(vec3 albSrgb, vec3 alb, vec3 N, vec3 V, float g) {
    if (g <= 0.001 || HOSTILE_GLOW <= 0.0) return vec3(0.0);
    vec3 neon = neonOf(alb);
    float lumT = luma(albSrgb);
    float rim = pow(1.0 - saturate(abs(dot(N, -V))), 2.5);
    float pulse = 0.75 + 0.25 * sin(frameTimeCounter * 2.2 + playerPos.y * 1.5);
    vec3 e = neon * (0.10 + lumT * 0.7 + rim * (0.4 + lumT) * 1.4) * pulse
           + neon * brightParts(albSrgb) * 2.6;
    return e * g * HOSTILE_GLOW;
}

// Ajolotes: brillan con el color de su propia textura (rosa, dorado, cian, azul...)
vec3 axolotlGlow(vec3 albSrgb, vec3 alb, vec3 N, vec3 V, float g) {
    if (AXOLOTL_GLOW <= 0.0) return vec3(0.0);
    g = max(g, 0.35);
    vec3 neon = neonOf(alb);
    float lumT = luma(albSrgb);
    float rim = pow(1.0 - saturate(abs(dot(N, -V))), 2.5);
    float pulse = 0.8 + 0.2 * sin(frameTimeCounter * 1.4 + playerPos.x * 2.0);
    vec3 e = neon * (0.15 + lumT * 0.6 + rim * 1.2) * pulse + neon * brightParts(albSrgb) * 2.0;
    return e * g * AXOLOTL_GLOW;
}
#endif

// Las variantes translúcidas escriben alfa 0 en colortex1 (sin cambios por blending).
/* RENDERTARGETS: 0,1,2,4 */
layout(location = 0) out vec4 outColor;
layout(location = 1) out vec4 outData;
layout(location = 2) out vec4 outPos;
layout(location = 3) out vec4 outMat;

void main() {
    #ifdef BASIC
    vec4 albedo = glcolor;
    #else
    vec4 albedo = texture(gtexture, texcoord) * glcolor;
    #endif
    if (albedo.a < 0.02) discard;
    outData = vec4(0.0);
    outPos = vec4(0.0);
    outMat = vec4(0.0);

    #ifdef ENTITIES
    albedo.rgb = mix(albedo.rgb, entityColor.rgb, entityColor.a);
    #endif

    vec3 alb = toLinear(albedo.rgb);
    vec3 sunDirW = normalize(mat3(gbufferModelViewInverse) * sunPosition);

    #if defined EMISSIVE
    outColor = vec4(alb * 3.0, albedo.a);
    #elif defined WEATHER
    vec3 amb = ambientColorAt(sunDirW) * 2.0 + blockLightColor(lmcoord.x);
    outColor = vec4(alb * amb * vec3(0.8, 0.95, 1.1), albedo.a * 0.45);
    #elif defined BASIC
    outColor = vec4(alb, albedo.a);
    #else
    vec3 N = normalize(normalW);
    #ifdef PARTICLES
    N = vec3(0.0, 1.0, 0.0);
    vec3 shadow = vec3(1.0);
    #else
    vec3 lightDirW = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    vec3 shadow = getShadow(shadowClip, dot(N, lightDirW));
    #endif
    vec2 lm = lmcoord;
    vec3 col = computeLighting(alb, N, lm, shadow, false, sunDirW, playerPos);
    float emis = 0.0;
    #ifdef ENTITIES
    float gAmt = glowAmount(lm, sunDirW);
    vec3 eg = vec3(0.0);
    if (isHostileId(entityId)) eg = hostileGlow(albedo.rgb, alb, N, normalize(playerPos), gAmt);
    else if (entityId == ID_AXOLOTL) eg = axolotlGlow(albedo.rgb, alb, N, normalize(playerPos), gAmt);
    col += eg;
    emis = saturate(luma(eg));
    if (entityId == ID_ARROW || isHostileId(entityId)) {
        float fm = fireMask(albedo.rgb);
        vec3 fire = alb * fm * 6.0;
        col += fire;
        emis = max(emis, saturate(fm));
    }
    #endif
    outColor = vec4(col, albedo.a);
    #ifndef PARTICLES
    #ifdef HAND
    outData = vec4(lmcoord.y, 0.0, float(MAT_HAND) / 255.0, albedo.a);
    #else
    outData = vec4(lmcoord.y, emis, float(MAT_ENTITY) / 255.0, albedo.a);
    #endif
    outPos = vec4(playerPos, albedo.a);
    outMat = vec4(encodeNormal(N), 0.0, albedo.a);
    #endif
    #endif
}
#endif
