# Guía del proyecto VectorRace

Lee este archivo al empezar cada sesión de trabajo en el repositorio.

## Estructura

- `scenes/main.tscn`: escena de entrada; `scripts/editor/track_editor.gd` construye el mundo y la interfaz.
- `scripts/editor/`: editor de pistas, tarjetas, paneles del HUD, visuales de carretera, decoración, fondo `MountainBackdrop`, vista de checkpoints y zonas.
- `scripts/track/`: datos de pista y piezas, validación, límites de carretera, zonas de superficie, checkpoints y zona de frenado.
- `scripts/car/`: `CarPhysics` contiene la física base; `VectorCar` la usa durante la conducción; `RaceAttempt` registra intentos y calcula medallas; `PlanningChallenge` prepara el reto de planeación.
- `scripts/preview/`: coche de vista previa del editor.
- `tracks/`: pistas de ejemplo en recursos `.tres`.
- `assets/`: kit visual, coches y recursos gráficos.

## Sistemas

- **Editor:** coloca, borra, rota y visualiza piezas; guarda y carga pistas; presenta acciones y herramientas.
- **Pistas:** `TrackData` guarda cuadrícula, piezas y objetivos; `TrackValidator` comprueba una ruta continua de salida a meta.
- **Física:** `CarPhysics.step()` integra posición, velocidad y aceleración; superficies modifican fuerzas mediante sus parámetros existentes.
- **Medallas:** `RaceAttempt` evalúa tiempo, permanencia en carretera, frenado en zona y velocidad de llegada.
- **Checkpoints:** datos y vistas de hitos; el editor lleva el orden, los bonos y la reaparición de práctica.
- **Zonas:** impulso, aceite y arena se guardan en `SurfaceZoneData` y afectan el coche al contacto.
- **HUD:** `UITheme`, paneles y tarjetas muestran estado, vectores, telemetría, medallas y controles.
- **Fondo:** `MountainBackdrop` genera cielo, terreno y nubes alrededor de la plataforma.

## Reglas de trabajo

- No tocar física base ni lógica de medallas sin avisar expresamente.
- Preferir GDScript tipado y funciones pequeñas y simples.
- No añadir plugins.
- Hacer un commit claro por cada punto solicitado. Ejecutar el proyecto sin errores antes de pasar al siguiente punto.
- No incluir archivos ajenos o no rastreados en los commits.

## Cómo probar

- Ejecutar la escena: `/home/ttomer/.local/share/bin/Godot.x86_64 --path .`.
- Comprobar errores de arranque: `/home/ttomer/.local/share/bin/Godot.x86_64 --headless --path . --quit-after 5`.
- Las pruebas de humo están en `scripts/**/**_smoke.gd` y se pueden ejecutar con `--headless --path . --script res://ruta/al_smoke.gd`.
- Para el layout, probar ventanas de 1280×720 y 1920×1080; comprobar barra superior, acciones, barra inferior y encuadre de pista.

## Decisiones tomadas

- En una pista vacía, la cámara muestra la cuadrícula inicial para permitir colocar la primera pieza; con piezas, encuadra su contenido.
- Los atajos numéricos del editor siguen el orden visible de las tarjetas: 1–6 piezas, 7–9 zonas y 0 Borrar.
- La cuadrícula nueva empieza en 7 × 6 celdas y crece para reservar hasta 2 celdas alrededor de cada pieza, con límite de 24 × 18. Los presets guardan su propia cuadrícula ajustada al contenido. La cámara del editor encuadra las piezas cuando existen.
- En «Planear y conducir», la línea de tiempo editable sustituye la entrada manual de coordenadas; el flujo anterior de comprobación se conserva para compatibilidad con la prueba de humo existente.
- La predicción comienza en el estado inicial del reto de planeación. Los bloques cambian acelerador y freno con la misma integración de `CarPhysics`; no incluyen giro, así que conservan el rumbo inicial. El valor editable de frenado escala la fuerza de freno hasta su máximo habitual; el valor por defecto de conducción normal sigue siendo 1.
- «Conducir con mi plan» empieza desde ese mismo estado inicial, aplica los bloques sin dirección manual y se detiene al acabar el último bloque o cruzar la meta. La comparación usa posiciones interpoladas al mismo tiempo; la conducción directa mantiene sus controles habituales.
- Auto-frenar apunta al centro de la zona de frenado. Usa `d = v²/(2a)` y propone mantener velocidad hasta `t = (distancia al objetivo - d)/v`, seguido de frenar; redondea los bloques a décimas de segundo. La fórmula es una estimación y la trayectoria predicha muestra el resultado con resistencia y superficies.
- La curva en S tiene tarjeta propia; las variantes de Recta (normal, larga, ancha y transición) se eligen con la flecha pegada a su tarjeta. Los atajos 0–9 siguen igual. La curva en S desplaza una celda lateral en dos de avance; `roadCurved.glb` solo desplaza media celda, por lo que la vista genera su asfalto desde el `Curve2D` para que los puertos coincidan.
- La recta larga ocupa 1 × 2 celdas (2 × 1 al girarla). `footprint_size()` da el rectángulo ocupado; `footprint()` conserva el lado máximo para compatibilidad con vistas anteriores.
- «Recta ancha» usa `roadStraightLong.glb` sin escalar, más asfalto ancho de `ArrayMesh`; ocupa 3 × 2 celdas (rotada: 2 × 3). `roadSide.glb` no sirve como recta ancha constante porque se ensancha solo hacia un lado en el tramo central.
- La transición ancho→angosto es una pieza recta de 3 × 2 celdas (rotada: 2 × 3) con malla `ArrayMesh`; interpola linealmente el semiancho de 0,75 a 0,45 sin modificar los modelos del kit. `TrackRoadLimits.distance_for_road_rule()` ajusta solo la caída y la indicación visual de salida; las medallas y los checkpoints siguen recibiendo la distancia original al eje.
- El estilo de todas las piezas se dibuja desde su `Curve2D`: asfalto oscuro, kerbs rojiblancos y línea central discontinua. Salida y meta extienden solo su ruta visual hasta el borde de la celda; su ruta de juego no cambia. Las marcas se dibujan por debajo de las zonas de superficie.
- La decoración se coloca solo si la caja real de su modelo cabe fuera de las celdas de pista y queda al menos a 0,20 celdas del borde de carretera calculado desde `Curve2D` y el ancho local; si no cabe, se omite.
- Las montañas crecen detrás y a los lados de la plataforma, pero todos sus picos quedan al menos dos unidades por debajo del plano de la pista. No se añaden cordilleras pegadas a la cámara.
- El terreno usa colores de vértice entre azul medio, roca clara y nieve solo cerca de la cota máxima; se dibuja sin sombreado direccional para evitar bandas oscuras de las normales.
- El encuadre del editor apunta a que las piezas ocupen cerca del 65 % del área libre del HUD. Si la plataforma con su margen de dos celdas exige alejar más la cámara, prevalece mostrar la plataforma completa sin taparla con la barra inferior.
