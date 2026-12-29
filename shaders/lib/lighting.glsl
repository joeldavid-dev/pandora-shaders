// Iluminación: sol/luna, cielo ambiente, luz de bloques y luz dinámica de mano.

vec2 distortShadow(vec2 p) {
    float f = length(p) * 0.85 + 0.15;
    return p / f;
}

vec3 lightColorAt(vec3 sunDirW) {
    float tw = twilightFactor(sunDirW);
    vec3 dayC  = vec3(1.00, 0.94, 0.86) * 2.5;
    vec3 setC  = vec3(1.00, 0.50, 0.34) * 1.6;
    vec3 moonC = vec3(0.38, 0.48, 1.00) * 0.10 * NIGHT_BRIGHTNESS;
    vec3 sunC = mix(dayC, setC, tw);
    vec3 c = sunDirW.y > 0.0 ? sunC : moonC;
    c *= smoothstep(0.0, 0.07, abs(sunDirW.y));
    return c * SUN_INTENSITY * (1.0 - rainStrength * 0.75);
}

vec3 ambientColorAt(vec3 sunDirW) {
    float day = dayFactor(sunDirW);
    float tw = twilightFactor(sunDirW);
    vec3 dayA   = vec3(0.26, 0.48, 0.74) * 0.85;
    vec3 setA   = vec3(0.45, 0.28, 0.52) * 0.45;
    vec3 nightA = vec3(0.10, 0.12, 0.32) * 0.15 * NIGHT_BRIGHTNESS;
    vec3 a = mix(nightA, dayA, day);
    a = mix(a, setA, tw * 0.6);
    a = mix(a, vec3(luma(a)) * 0.8, rainStrength * 0.6);
    return a * AMBIENT_INTENSITY;
}

vec3 blockLightColor(float bl) {
    vec3 c = vec3(BLOCKLIGHT_R, BLOCKLIGHT_G, BLOCKLIGHT_B);
    return c * (pow(bl, 3.2) * 2.6 + bl * 0.05);
}

// ---------------- Luz de mano ----------------
// Colores por objeto (item.properties). 0 = usar color de luz de bloques.
vec3 heldLightColor(int item) {
    if (item == 20001) return vec3(1.00, 0.62, 0.30);   // antorcha
    if (item == 20002) return vec3(0.30, 0.75, 1.00);   // fuego de almas
    if (item == 20003) return vec3(1.00, 0.78, 0.45);   // farol, piedra luminosa
    if (item == 20004) return vec3(0.35, 0.95, 1.00);   // farol marino, bayas luminosas
    if (item == 20005) return vec3(1.00, 0.20, 0.12);   // redstone
    if (item == 20006) return vec3(0.85, 0.80, 1.00);   // vara del End, ranaluces, amatista
    if (item == 20007) return vec3(1.00, 0.40, 0.10);   // lava, vara de blaze
    if (item == 20008) return vec3(0.55, 1.00, 0.55);   // antorcha de cobre
    return vec3(BLOCKLIGHT_R, BLOCKLIGHT_G, BLOCKLIGHT_B);
}
float heldLightLevel(int item, int level) {
    float l = float(level);
    if (item == 20004 || item == 20006) l = max(l, 10.0);   // objetos que brillan sin ser bloque de luz
    if (item == 20007) l = max(l, 13.0);
    return l;
}

// playerPos: posición relativa a la cámara. N: normal mundo.
vec3 handLight(vec3 playerPos, vec3 N) {
    #ifdef HANDLIGHT
    float l1 = heldLightLevel(heldItemId, heldBlockLightValue);
    float l2 = heldLightLevel(heldItemId2, heldBlockLightValue2);
    if (l1 + l2 < 0.5) return vec3(0.0);
    vec3 origin = vec3(0.0, -0.25, 0.0);
    vec3 toL = origin - playerPos;
    float d = length(toL);
    float wrap = 0.35 + 0.65 * saturate(dot(N, toL / max(d, 1e-3)));
    vec3 c = vec3(0.0);
    if (l1 > 0.5) c += heldLightColor(heldItemId)  * sq(saturate(1.0 - d / l1)) * (l1 / 15.0);
    if (l2 > 0.5) c += heldLightColor(heldItemId2) * sq(saturate(1.0 - d / l2)) * (l2 / 15.0);
    return c * wrap * 2.4 * HANDLIGHT_STRENGTH;
    #else
    return vec3(0.0);
    #endif
}

// alb: albedo lineal. shadow: luz que llega (rgb, ya incluye vidrio tintado).
vec3 computeLighting(vec3 alb, vec3 N, vec2 lm, vec3 shadow, bool foliage, vec3 sunDirW, vec3 playerPos) {
    vec3 lightDirW = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    float ndl = dot(N, lightDirW);
    ndl = foliage ? 0.55 + 0.45 * abs(ndl) : saturate(ndl);

    float sky = lm.y;
    #ifdef SHADOWS
    vec3 direct = ndl * shadow * smoothstep(0.02, 0.35, sky);
    #else
    vec3 direct = vec3(ndl * pow(sky, 4.0));
    #endif

    vec3 light = lightColorAt(sunDirW) * direct;
    light += ambientColorAt(sunDirW) * sky * sky * (0.78 + 0.22 * N.y);
    light += blockLightColor(lm.x);
    light += handLight(playerPos, N);
    light += vec3(0.018, 0.020, 0.032) + nightVision * vec3(0.25);
    return alb * light;
}

// Brillo especular del sol/luna (Blinn-Phong) para metales, pulidos y superficies mojadas.
vec3 specularHighlight(vec3 N, vec3 V, vec3 shadow, float rough, float strength, vec3 sunDirW) {
    vec3 L = normalize(mat3(gbufferModelViewInverse) * shadowLightPosition);
    vec3 H = normalize(L - V);
    float shin = mix(600.0, 30.0, rough);
    float s = pow(saturate(dot(N, H)), shin) * (shin + 8.0) / 25.0;
    return lightColorAt(sunDirW) * shadow * s * strength * saturate(dot(N, L) * 4.0);
}
