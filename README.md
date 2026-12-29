# Pandora Shaders

Shader pack para **Minecraft Java + Iris** que transforma el mundo en una luna alienígena bioluminiscente de estilo fantástico.

## Instalación

1. Instala [Iris Shaders](https://irisshaders.dev) (con Fabric o NeoForge) para tu versión de Minecraft.
2. Copia `PandoraShaders.zip` (o la carpeta del proyecto, que contiene `shaders/`) en `.minecraft/shaderpacks/`.
3. En el juego: **Opciones → Ajustes de vídeo → Shader Packs → Pandora Shaders**.
4. Todas las opciones se ajustan desde el botón **Opciones de shader** (menú en español).

## Efectos

| Efecto | Cómo funciona |
|---|---|
| **Agua fluorescente al moverte** | Un mapa persistente (colortex7) guarda tu rastro durante unos segundos. Donde pasas, el agua se ilumina de cian con destellos y ondas; al nadar bajo el agua se forma una estela luminosa volumétrica. |
| **Plancton** | Píxeles azules sueltos (estilo pixelado) que derivan en pequeños bancos por la superficie del agua de noche. |
| **Olas del jugador** | Al entrar y moverte en el agua se forman ondas circulares a tu alrededor, con relieve, sombreado según la luz y espuma en las crestas; un chapuzón desde altura las hace más fuertes. |
| **Plantas y árboles bioluminiscentes de noche** | Pasto, helechos, flores (pétalos en neón), hojas (el mismo brillo de la hierba, con un tono por árbol), hongos, enredaderas, kelp y nenúfares. También brillan en cuevas. |
| **Pasto fluorescente + rastro** | El pasto muestra puntitos blancos dispersos de noche y se ilumina en turquesa tenue donde caminas. |
| **Minerales brillantes** | Solo los píxeles del mineral brillan con su propio color (diamante cian, redstone roja, etc.). El carbón emite un tenue violeta. Amatista y obsidiana llorosa también brillan. |
| **Cielo estrellado de otra galaxia** | Tres capas de estrellas de colores (incluidas cian y magenta), banda galáctica con nebulosas turquesa/magenta/violeta y polvo oscuro, auroras. Las estrellas rotan con la noche. |
| **Planetas detallados** | Estilo pixelado opcional que encaja con Minecraft. Un gigante gaseoso con bandas, tormenta ovalada, atmósfera y anillos (con sombra del planeta) **fijo en el cielo del norte**, como corresponde a una luna en rotación síncrona; muestra fases según el sol. Dos lunas en órbita (una rocosa con cráteres, otra helada con grietas) y un planeta rojo lejano. |
| **Cielos irreales de día** | Cénit azul profundo, franja turquesa y horizonte lavanda-rosado, atardeceres magenta-coral, halo solar de 22° iridiscente y cirros iridiscentes. |
| **Colores saturados de día** | Saturación extra diurna, vibrance y follaje desplazado hacia el turquesa. |
| **Objetos celestes de Núremberg (1561)** | Orbes con anillo, cruces 3D, tubos con aros, discos con cúpulas, bipirámides y ruedas, construidos con vóxeles (bloques metálicos, con oclusión estilo Minecraft y luces simétricas) en cromo, oro, cobre rojo, acero negro y titanio azul. Flotan a ~290 bloques, giran lentamente, reflejan el cielo y tienen vetas luminosas que de noche brillan. Aparecen de vez en cuando (cada uno tiene su ventana de visibilidad en ciclos de 6 minutos) y tienen paralaje real: puedes caminar bajo ellos. |
| **Sombras avanzadas** | Penumbra variable (más suave cuanto más lejos está el objeto que proyecta la sombra), sombras de color a través de vidrio tintado y oclusión ambiental en rincones y bajo el follaje. |
| **Luz en la mano** | Antorchas, faroles, farol marino, bayas luminosas, lava, etc. iluminan a tu alrededor con su propio color (mano principal y secundaria). |
| **Vidrio rugoso** | Los paneles y bloques de vidrio tienen relieve (lomas + grano pixelado) que deforma los reflejos y lo que se ve a través. Se puede desactivar. |
| **Reflejos** | Reflejos en pantalla en agua, vidrio, hielo, metales (hierro, cobre, oro, netherita…) y bloques pulidos. Con lluvia el suelo y el pasto expuestos se oscurecen, reflejan y muestran ondas de gotas. |
| **Mobs hostiles brillantes** | De noche y en la oscuridad, zombis, esqueletos, creepers, arañas, etc. brillan con bloom en el color de su propia textura (creeper verde, ojos rojos de araña, túnica morada de bruja, ojos morados de enderman...). Los ajolotes brillan con el color de su variante. El fuego de las flechas en llamas y de los mobs que arden también brilla. Lista en `entity.properties`. |
| **Estilos** | *Explorador de mundos* (por defecto): Pandora completo. *Terrícola*: cielo azul terrestre con el sol, la luna y las nubes de Minecraft; sin planetas, galaxia, ovnis, esporas, follaje luminoso ni rastro en el pasto. Conserva auroras, rastro luminoso en el agua, plancton, flores y arbustos luminosos, mobs y minerales brillantes, saturación y reflejos, con bloom más discreto. |
| **Perfiles de calidad** | Patata (gráficos integrados), Intermedio, Alto (por defecto) y Extremo. Conservan los mismos efectos y solo cambian resolución y muestras. |
| **Extras** | Esporas bioluminiscentes que flotan de noche, bruma baja nocturna, plantas con viento, sombras suaves, bloom, niebla atmosférica, ambiente submarino turquesa. |

## Estructura

```
shaders/
├── shaders.properties     Menú, ajustes de Iris
├── block.properties       IDs de bloques (plantas, minerales, agua…)
├── lang/                  Textos del menú (es / en)
├── lib/                   Código compartido
│   ├── settings.glsl      Todas las opciones
│   ├── sky.glsl           Cielo, estrellas, nebulosa, planetas
│   ├── objects.glsl       Objetos de Núremberg (SDF trazados por rayos)
│   ├── glow.glsl          Bioluminiscencia por bloque
│   └── …
├── program/               Implementación de cada pase
├── *.vsh / *.fsh          Puntos de entrada (Overworld)
├── world-1/               Nether
└── world1/                End
```

Pases: `shadow` → `gbuffers_*` → `deferred` (oclusión ambiental) → `deferred1` (cielo, objetos, aplica AO) → `composite` (actualiza el rastro) → `composite1` (reflejos) → `composite2` (brillo del rastro, niebla, esporas) → `composite3` (bloom) → `final` (tonemapping y color).

## Notas

- El rastro y las olas siguen al personaje (uniform `eyePosition` de Iris), también en tercera persona.
- Los shaders no saben dónde están las entidades, así que una flecha en llamas brilla pero no ilumina los bloques. Para eso, instala un mod de luces dinámicas como LambDynamicLights: el pack usa el mapa de luz de Minecraft y respeta esa luz.
- Si el rendimiento es bajo, elige el perfil *Patata* o *Intermedio* en el menú de opciones del shader.
- Las nubes de Minecraft vienen desactivadas; se activan en *Cielo y planetas → Nubes de Minecraft*.
- Se recomienda usar el renderizador OpenGL: con Vulkan, Iris todavía no maneja bien las sombras de este pack.
