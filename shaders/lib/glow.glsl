// Bioluminiscencia de bloques. Los IDs vienen de block.properties.
#define ID_PLANT        10001
#define ID_FLOWER       10002
#define ID_TALL_LOWER   10003
#define ID_TALL_UPPER   10004
#define ID_BUSH         10005
#define ID_FIREFLY_BUSH 10006
#define ID_LEAVES       10010
#define ID_LOG          10011
#define ID_GRASS_BLOCK  10012
#define ID_VINE         10013
#define ID_MUSHROOM     10014
#define ID_AQUATIC      10015
#define ID_STALK        10016
#define ID_LILY         10017
#define ID_MOSS         10018
#define ID_ORE          10020
#define ID_CRYSTAL      10021
#define ID_COAL         10022
#define ID_LIGHT        10040
#define ID_LAVA         10041
#define ID_WATER        10030
#define ID_TRANSLUCENT  10031

bool isFoliageId(int id) {
    return (id >= ID_PLANT && id <= ID_FIREFLY_BUSH) || id == ID_LEAVES || id == ID_VINE ||
           id == ID_AQUATIC || id == ID_LILY || id == ID_STALK;
}
bool isGroundGrassId(int id) {
    return id == ID_PLANT || id == ID_TALL_LOWER || id == ID_TALL_UPPER || id == ID_GRASS_BLOCK ||
           id == ID_BUSH || id == ID_FIREFLY_BUSH ||
           id == ID_FLOWER || id == ID_MOSS;
}

// Desplaza los verdes hacia el turquesa típico de la selva de Pandora
vec3 tealShift(vec3 c) {
    float g = c.g;
    c.b = mix(c.b, max(c.b, g * 0.85), FOLIAGE_TEAL);
    c.r *= 1.0 - 0.30 * FOLIAGE_TEAL;
    return c;
}

float glowPulse(vec3 wp) {
    #ifdef GLOW_PULSE
    float h = hash13(floor(wp * 0.5));
    return 0.72 + 0.28 * sin(frameTimeCounter * 1.2 + h * TAU + wp.y * 0.3);
    #else
    return 1.0;
    #endif
}

// Brillo de la hierba: vetas + destellos sueltos, modulado por "tip" (0..1)
vec3 herbGlow(vec3 wp, float lumT, float bh, float tip) {
    vec3 c = pandoraPalette(0.02 + vnoise2(wp.xz * 0.05) * 0.40 + bh * 0.10);
    float veins = smoothstep(0.55, 0.85, vnoise3(wp * vec3(9.0, 3.0, 9.0)));
    float h = hash13(floor(wp * 16.0));
    float sparkle = step(0.975, h) * (0.5 + 0.5 * sin(frameTimeCounter * 2.0 + h * 60.0));
    return (c * tip * (0.35 + 0.65 * veins) * (0.35 + lumT) + vec3(1.0) * sparkle * 1.0) * 0.85;
}

// albSrgb: color de textura * color de vértice (sRGB). texSrgb: textura sola.
vec3 bioGlow(int id, vec3 albSrgb, vec3 texSrgb, vec3 wp, vec3 N, float night, vec2 lm) {
    float mx = max(albSrgb.r, max(albSrgb.g, albSrgb.b));
    float mn = min(albSrgb.r, min(albSrgb.g, albSrgb.b));
    float sat = (mx - mn) / (mx + 1e-3);
    float lumT = luma(texSrgb);
    vec3 albLin = toLinear(albSrgb);

    // ---- Minerales: siempre brillan (sobre todo en la oscuridad) ----
    if (id == ID_ORE) {
        float mask = smoothstep(0.16, 0.42, sat) * smoothstep(0.15, 0.4, mx);
        vec3 c = albLin / max(luma(albLin), 0.04);
        return c * mask * 0.45 * ORE_GLOW * (0.8 + 0.4 * glowPulse(wp));
    }
    if (id == ID_COAL) {
        float mask = smoothstep(0.28, 0.12, lumT);
        return vec3(0.45, 0.22, 1.0) * mask * 0.25 * ORE_GLOW * glowPulse(wp);
    }
    if (id == ID_CRYSTAL) {
        return albLin * (0.8 + 0.6 * smoothstep(0.5, 0.9, lumT)) * 1.4 * ORE_GLOW;
    }
    if (id == ID_LIGHT) {
        return albLin * smoothstep(0.45, 0.9, lumT) * 3.0;
    }
    if (id == ID_LAVA) {
        return albLin * 3.0;
    }

    // ---- Flora: brilla de noche y en zonas oscuras ----
    float g = max(night, GLOW_IN_CAVES * (1.0 - lm.y));
    #if defined DIM_NETHER || defined DIM_END
    g = 1.0;
    #endif
    if (g <= 0.001) return vec3(0.0);
    #if STYLE_MODE == 1
    // Terrícola: solo flores y arbustos conservan su brillo
    if (id != ID_FLOWER && id != ID_BUSH && id != ID_FIREFLY_BUSH) return vec3(0.0);
    #endif
    float pulse = glowPulse(wp);
    vec3 bp = floor(wp + 0.001);
    float bh = hash13(bp);
    vec3 e = vec3(0.0);

    if (id == ID_PLANT || id == ID_TALL_LOWER || id == ID_TALL_UPPER) {
        // Hierba fluorescente: las hojas brillan más hacia la punta, con vetas y destellos sueltos
        float hgt = (id == ID_TALL_UPPER) ? 0.5 + 0.5 * fract(wp.y + 0.001)
                  : (id == ID_TALL_LOWER) ? 0.5 * fract(wp.y + 0.001) : fract(wp.y + 0.001);
        e = herbGlow(wp, lumT, bh, smoothstep(0.15, 1.0, hgt)) * PLANT_GLOW;
    }
    else if (id == ID_BUSH) {
        float spots = smoothstep(0.62, 0.84, vnoise3(wp * 5.0 + 3.0));
        vec3 c = pandoraPalette(0.08 + bh * 0.35);
        e = c * (0.12 + spots) * (0.35 + lumT) * 0.8 * PLANT_GLOW;
    }
    else if (id == ID_FIREFLY_BUSH) {
        // Base verde-azulada + luciérnagas: puntos cálidos que se encienden y apagan
        float spots = smoothstep(0.62, 0.86, vnoise3(wp * 5.0 + 7.0));
        e = vec3(0.10, 0.85, 0.60) * (0.10 + spots * 0.6) * (0.35 + lumT) * PLANT_GLOW;
        vec3 cell = floor(wp * 8.0);
        float h = hash13(cell);
        float blink = smoothstep(0.55, 1.0, sin(frameTimeCounter * (0.8 + h * 1.5) + h * 40.0));
        e += vec3(1.0, 0.85, 0.30) * step(0.9, h) * blink * 3.0 * PLANT_GLOW;
    }
    else if (id == ID_FLOWER) {
        float mask = smoothstep(0.25, 0.60, sat);
        vec3 neon = albLin / max(mx * mx, 0.05);
        e = (neon * mask * 1.4 + pandoraPalette(bh) * 0.1) * PLANT_GLOW;
    }
    else if (id == ID_LEAVES || id == ID_VINE) {
        // Mismo brillo que la hierba; cada árbol con su tono
        float treeBh = hash13(floor(wp / 7.0));
        e = herbGlow(wp, lumT, treeBh, 0.6) * LEAF_GLOW;
    }
    else if (id == ID_GRASS_BLOCK || id == ID_MOSS) {
        float top = smoothstep(0.5, 0.8, N.y);
        // Puntitos brillantes dispersos (≈1 de cada 70 píxeles), cada uno con su parpadeo
        float h = hash12(floor(wp.xz * 16.0));
        float dotv = step(0.986, h);
        float tw = 0.45 + 0.55 * sin(frameTimeCounter * (0.8 + 2.0 * fract(h * 53.0)) + h * 80.0);
        vec3 c = vec3(1.0);   // puntitos blancos
        e = c * dotv * max(tw, 0.0) * top * 1.8 * GRASS_GLOW;
    }
    else if (id == ID_MUSHROOM) {
        vec3 neon = albLin / max(mx * mx, 0.05);
        e = (neon * 0.7 + vec3(0.2, 0.6, 1.0) * 0.3) * (0.4 + lumT) * 1.2 * PLANT_GLOW;
    }
    else if (id == ID_AQUATIC) {
        float spots = smoothstep(0.5, 0.8, vnoise3(wp * 4.0 + frameTimeCounter * 0.2));
        e = mix(vec3(0.05, 1.0, 0.65), vec3(0.2, 0.5, 1.0), bh) * (0.25 + spots) * 0.9 * PLANT_GLOW;
        g = max(g, 0.35);
    }
    else if (id == ID_LILY) {
        float ring = smoothstep(0.08, 0.0, abs(length(fract(wp.xz) - 0.5) - 0.3));
        e = vec3(0.6, 0.25, 1.0) * ring * 1.2 * PLANT_GLOW;
    }
    else if (id == ID_STALK) {
        float stripe = smoothstep(0.08, 0.0, abs(fract(wp.y * 2.0 + bh) - 0.5) - 0.42);
        e = pandoraPalette(0.1 + bh * 0.3) * (stripe * 0.8 + 0.05) * PLANT_GLOW;
    }

    return e * g * pulse;
}
