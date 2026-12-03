# Declaración de Uso de Inteligencia Artificial

**Estudiante:** Christian José Martínez
**Curso:** Compiladores e Intérpretes
**Profesor:** Wilian A. Martínez
**Actividad:** Proyecto Final
**Proyecto:** ForgeAxon Compiler + integración con robot humanoide en página web

## Declaración

Para el desarrollo de este proyecto utilicé herramientas de Inteligencia Artificial
como **apoyo**, de acuerdo con la Guía Institucional para el Uso Responsable de la IA
en Entornos Educativos.

### Alcance del uso de IA

El uso de IA en este proyecto final se limitó estrictamente a la **infraestructura
de demostración** (extensiones al lenguaje y la página web del robot). Los 10 ejemplos
`.axon` que demuestran las capacidades del lenguaje fueron escritos a mano por mí,
con el único apoyo conceptual de la IA (sugerencias de qué feature demostrar en
cada ejemplo).

### En qué usé IA

**1. Extensiones al compilador para la demo final:**
- Palabra reservada `say` para emisión de voz del robot (scanner.l, parser.y,
  ast.h, ast.c).
- Palabra reservada `play` para disparar animaciones del robot (mismo patrón que `say`).
- Nuevo módulo `generator.c` + `generator.h` que recorre el AST y produce un
  archivo JSON con la secuencia de acciones (hablar / animar) que el robot
  debe ejecutar.
- Modificación de `main.c` y `Makefile` para integrar el generator al pipeline
  del compilador.

**2. Integración con robot humanoide en página web:**
- Página web con Three.js (`web/index.html`) que carga un modelo humanoide
  rigged descargado de Mixamo (`web/animaciones/*.fbx`).
- Motor de reproducción de recetas: lee el JSON generado por el compilador y
  ejecuta cada paso en secuencia (animación + voz + espera).
- Síntesis de voz con la API `speechSynthesis` del navegador.
- Sistema de descubrimiento automático de recetas mediante `web/recetas/index.json`
  para que cada nuevo `.axon` aparezca como un botón en la interfaz.

### Aporte y criterio propio

- El **diseño del lenguaje ForgeAxon es mío**: todas las palabras reservadas
  (`move`, `stay`, `behavior`, `give`, `when`, `otherwise`, `pack of`) y su
  personalidad orientada a control de robot fueron decisiones mías tomadas a
  lo largo del curso.
- La **decisión de agregar `say` y `play`** como extensiones orientadas a la
  demo final fue mía, tomada específicamente para evitar integrarme con hardware
  real (Arduino) o con un modelo Blender incompleto, manteniendo el foco en que
  el lenguaje siga siendo un DSL para control de robot.
- Los **10 ejemplos `.axon`** fueron escritos por mí a mano. La IA solo me
  sugirió qué feature del lenguaje demostrar en cada ejemplo, pero el código
  en ForgeAxon lo escribí yo.
- Validé cada paso del pipeline: compilé cada `.axon`, verifiqué que el JSON
  generado fuera correcto, confirmé que la página web ejecutara la secuencia
  esperada, y detecté limitaciones conocidas que están documentadas en la
  presentación (sin propagación de constantes, sin asignación post-declaración,
  sin loops).

### Reflexión crítica

Reconozco las limitaciones de lo construido y las defiendo como decisiones
conscientes de alcance, no como ausencias:

- El generator no propaga valores de parámetros de funciones hacia los `when`
  dentro de su cuerpo. Es análisis de constantes que queda como siguiente
  iteración.
- Los `pack of` validan a nivel semántico pero no se recorren (no hay loops),
  así que los uso declarativamente en los ejemplos.
- Los retornos de behaviors (`give` con valor) son válidos sintáctica y
  semánticamente pero no se capturan en el programa que llama, porque el
  lenguaje aún no tiene asignación post-declaración.

Entiendo cada una de estas limitaciones y puedo explicar por qué están fuera
del alcance del proyecto final.
