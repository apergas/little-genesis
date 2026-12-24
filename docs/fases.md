# Hoja de ruta

| Fase | Entrega | Cómo comprobarla |
|---|---|---|
| F0 · Base | Repositorio, escena inicial, documentación y prueba de arranque | Clonar, importar y abrir sin dependencias externas. Completar la validación en Windows y configurar las herramientas opcionales |
| F1 · Prototipo visual | Cámara táctil, zoom por gesto, agua, árboles, iluminación y un trabajador animado | Observar el mismo escenario en Android e iPhone, comparar las cuatro propuestas artísticas y medir rendimiento |
| F2 · Mecánicas | Colocación, rutas, economía, construcción, guardado y carga | Fundar un poblado, alimentar a sus habitantes y reabrir la partida sin duplicar recursos |
| F3 · Mundo vivo | Día y noche, restauración, clima, animales y estaciones progresivos | Cada cambio tiene una señal visible y una consecuencia medible |
| F4 · Autonomía | Alcalde, concejales aislados, ciencia y diario | Reproducir decisiones desde una semilla y demostrar mejoras útiles tras cubrir las necesidades básicas |
| F5 · Distribución | Calidad adaptable, consumo, controles y paquetes firmados | Instalar en teléfonos reales, medir sesiones prolongadas y revisar requisitos de ambas tiendas |

## Forma de trabajo

Empezar cada fase con un diseño breve y criterios verificables. Usar Boost para revisar el diseño, escribir un plan pequeño, implementarlo y comprobarlo antes de planificar el siguiente. Los resultados pueden cambiar el alcance posterior. Mantener una tabla de pruebas y cobertura cuando se incorpore lógica de simulación.

Usar main para versiones descargables y develop para integrar trabajo verificado. Crear ramas feature/LG-F1-camera desde develop, adaptando fase y nombre. Revisar el diff, ejecutar pruebas y eliminar únicamente las ramas de funcionalidad ya integradas. Conservar main, develop y release/*. Etiquetar entregas comprobadas mediante versiones semánticas. Al introducir partidas persistentes, versionar las reglas de simulación por separado.

Antes de comenzar F1 quedan por concretar orientación preferente, forma definitiva del mundo, estilo de la maqueta y dispositivos de referencia. El objetivo del primer ensayo es determinar si observar y manipular el entorno ya resulta agradable antes de invertir en la simulación.
