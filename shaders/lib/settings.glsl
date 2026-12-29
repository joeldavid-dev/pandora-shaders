/*
    Pandora Shaders - Ajustes
    Todas las opciones aparecen en el menú de Iris (Opciones de shader).
*/

// ---------- Estilo ----------
// 0 = Explorador de mundos (Pandora completo)
// 1 = Terrícola: sin efectos de otro planeta (cielo alienígena, planetas, ovnis, esporas,
//     follaje luminoso, rastro en el pasto); conserva auroras, rastro en el agua, plancton,
//     flores, arbustos, mobs, minerales y reflejos.
#define STYLE_MODE 0            // [0 1]

// ---------- Bioluminiscencia ----------
#define PLANT_GLOW 1.0          // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define LEAF_GLOW 1.0           // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define GRASS_GLOW 1.0          // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define ORE_GLOW 1.0            // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 2.0 3.0]
#define GLOW_IN_CAVES 0.6       // [0.0 0.2 0.4 0.6 0.8 1.0]
#define GLOW_PULSE              // Pulso lento de la bioluminiscencia
#define HOSTILE_GLOW 1.0        // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define AXOLOTL_GLOW 1.0        // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0]

// ---------- Rastro del jugador ----------
#define TRAIL_GLOW 1.0          // [0.0 0.5 1.0 1.5 2.0 3.0 4.0]
#define TRAIL_DURATION 3.0      // [1.0 2.0 3.0 4.0 6.0 8.0]
#define TRAIL_RADIUS 1.3        // [0.6 0.9 1.3 1.8 2.5]

// ---------- Agua ----------
#define WATER_WAVES 1.0         // [0.0 0.5 1.0 1.5 2.0]
#define WATER_PLANKTON 1.0      // [0.0 0.5 1.0 1.5 2.0]
#define WATER_ALPHA 0.75        // [0.3 0.4 0.5 0.62 0.75 0.9]
#define WATER_RIPPLES 1.0       // [0.0 0.5 1.0 1.5 2.0]

// ---------- Cielo ----------
#define STAR_DENSITY 1.0        // [0.25 0.5 0.75 1.0 1.5 2.0]
#define STAR_BRIGHTNESS 1.0     // [0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define NEBULA_STRENGTH 1.0     // [0.0 0.25 0.5 0.75 1.0 1.5 2.0]
#define GAS_GIANT               // Gigante gaseoso con anillos fijo en el cielo
#define GAS_GIANT_SIZE 0.17     // [0.08 0.11 0.14 0.17 0.21 0.25]
#define MOONS                   // Lunas en órbita
#define AURORA                  // Auroras nocturnas
#define CIRRUS                  // Nubes altas iridiscentes
#define SUN_HALO                // Halo de 22 grados alrededor del sol
//#define VANILLA_CLOUDS          // Nubes de Minecraft
#define PIXEL_PLANETS           // Planetas y lunas pixelados, al estilo Minecraft
#define PLANET_PIXELS 20        // [12 16 20 28 40]
#define SKY_SATURATION 1.0      // [0.5 0.75 1.0 1.25 1.5]

// ---------- Objetos celestes (Núremberg 1561) ----------
#define SKY_OBJECTS
#define SKY_OBJECT_DENSITY 0.65 // [0.2 0.35 0.5 0.65 0.8 1.0]
#define SKY_OBJECT_SIZE 1.0     // [0.5 0.75 1.0 1.25 1.5 2.0]
#define SKY_OBJECT_HEIGHT 290.0 // [220.0 260.0 290.0 330.0 380.0]
#define SKY_OBJECT_GLOW 1.0     // [0.0 0.5 1.0 1.5 2.0]
#define SKY_OBJECT_FREQUENCY 0.3 // [0.1 0.2 0.3 0.5 0.75 1.0]
#define VOXEL_OBJECTS           // Objetos hechos de vóxeles (estilo Minecraft)
#define SKY_OBJECT_VOXELS 16    // [8 12 16 20 24 32]
#define SKY_OBJECT_STEPS 56     // [24 40 56 80]

// ---------- Atmósfera ----------
#define SPORES                  // Esporas bioluminiscentes flotando de noche
#define SPORE_AMOUNT 1.0        // [0.25 0.5 0.75 1.0 1.5 2.0]
#define FOG_DENSITY 1.0         // [0.0 0.5 1.0 1.5 2.0 3.0]
#define WAVING_PLANTS
#define WAVING_STRENGTH 1.0     // [0.0 0.5 1.0 1.5 2.0]

// ---------- Iluminación ----------
#define SHADOWS
#define SHADOW_SOFTNESS 1.0     // [0.5 1.0 1.5 2.0 3.0]
#define COLORED_SHADOWS         // Sombras de color a través de vidrio tintado
#define SHADOW_PENUMBRA         // Penumbra: más suave cuanto más lejos está el objeto que la proyecta
#define SHADOW_SAMPLES 12       // [4 8 12 16 24]
#define AMBIENT_OCCLUSION       // Oclusión ambiental en pantalla (sombras de contacto en rincones)
#define AO_STRENGTH 1.0         // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define AO_RADIUS 0.7           // [0.3 0.5 0.7 1.0 1.5]
#define AO_SAMPLES 12           // [4 8 12 16]
#define HANDLIGHT               // Luz dinámica al sostener objetos luminosos
#define HANDLIGHT_STRENGTH 1.0  // [0.25 0.5 0.75 1.0 1.25 1.5 2.0]
#define SUN_INTENSITY 1.0       // [0.5 0.75 1.0 1.25 1.5]
#define AMBIENT_INTENSITY 1.0   // [0.5 0.75 1.0 1.25 1.5]
#define NIGHT_BRIGHTNESS 1.0    // [0.5 0.75 1.0 1.5 2.0 3.0]
#define BLOCKLIGHT_R 1.00       // [0.6 0.7 0.8 0.9 1.0]
#define BLOCKLIGHT_G 0.72       // [0.5 0.6 0.72 0.8 0.9 1.0]
#define BLOCKLIGHT_B 0.48       // [0.3 0.4 0.48 0.6 0.8 1.0]

// ---------- Reflejos ----------
#define REFLECTIONS             // Reflejos en pantalla (SSR)
#define GLASS_REFL              // Vidrio y hielo
#define METAL_REFL              // Hierro, cobre, oro, netherita...
#define GLASS_ROUGH             // Paneles de vidrio rugosos (relieve y distorsión)
#define GLASS_ROUGH_STRENGTH 1.0 // [0.5 1.0 1.5 2.0]
#define POLISHED_REFL           // Bloques pulidos, cuarzo, terracota esmaltada
#define RAIN_REFL               // Superficies mojadas al llover
#define REFL_STRENGTH 1.0       // [0.25 0.5 0.75 1.0 1.25 1.5]
#define WET_STRENGTH 1.0        // [0.25 0.5 0.75 1.0 1.5 2.0]
#define REFL_QUALITY 28         // [10 16 22 28 36 48]

// ---------- Post-procesado ----------
#define EXPOSURE 1.0            // [0.5 0.75 1.0 1.25 1.5 2.0]
#define SATURATION 1.6          // [0.8 0.9 1.0 1.1 1.2 1.35 1.5 1.6 1.8 2.0]
#define DAY_SATURATION 1.08     // [1.0 1.08 1.15 1.25 1.4 1.6]
#define VIBRANCE 0.15           // [0.0 0.15 0.35 0.5 0.75]
#define BLOOM_STRENGTH 1.0      // [0.0 0.25 0.5 0.75 1.0 1.5 2.0 3.0]
#define BLOOM_QUALITY 1         // [0 1]
#define VIGNETTE 0.35           // [0.0 0.2 0.35 0.5 0.7]
#define FOLIAGE_TEAL 0.25       // [0.0 0.15 0.25 0.35 0.5 0.75]

// ---------- Diagnóstico ----------
#define DEBUG_VIEW 0            // [0 1 2 3 4 5]

// ---------- Constantes internas ----------
#define TRAIL_RES 128
#define TRAIL_SCALE 4.0

#define MAT_NONE   0
#define MAT_WATER  1
#define MAT_GRASS  2
#define MAT_PLANT  3
#define MAT_CLOUD  4
#define MAT_ENTITY 5
#define MAT_HAND   6
#define MAT_GLASS  7

// ---------- Modo terrícola: apaga lo que emula otro planeta ----------
#if STYLE_MODE == 1
#undef GAS_GIANT
#undef MOONS
#undef CIRRUS
#undef SUN_HALO
#undef SKY_OBJECTS
#undef SPORES
#undef PIXEL_PLANETS
#endif
