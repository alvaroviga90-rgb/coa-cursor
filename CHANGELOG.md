# Historial de cambios

## 2.0 — 2026-08-05

- **Retirado el módulo de teñido del guantelete.** Se intentó durante toda la 1.x y no es viable:
  `SetCursor` es la única vía para cambiar el icono del cursor, solo acepta ficheros **BLP**, el arte
  original vive dentro de los `.MPQ`, y aun resolviendo eso solo daría colores precocinados
  reaplicados cada fotograma. Cuando `SetCursor` no puede cargar el fichero, el cliente pinta un
  cuadrado verde donde debería estar el cursor.
- **El addon ya no llama a `SetCursor` ni a `ResetCursor` en ningún momento.** Hay una comprobación
  en el banco de pruebas que cuenta esas llamadas en toda la sesión y exige que sean cero. Es
  imposible que te deje sin cursor.
- Quedan el círculo y el halo, con todo lo que ya tenían. La configuración guardada de las 1.x se
  limpia sola al cargar.
- Panel reducido a dos páginas: la principal y *Avanzado*.

## 1.4 — 2026-08-05

- Cursor transparente en BLP en lugar de TGA: el cargador de cursores no acepta TGA. *(Tampoco
  bastó; ver 2.0.)*

## 1.3 — 2026-08-05

- Retirado el método de ocultado "ruta inexistente": en CoA no oculta nada, pinta un cuadrado verde.

## 1.2 — 2026-08-05

- Primer intento de arreglo del cuadrado verde, apuntando el cursor a una textura transparente.
- Botón **"Ocultar cursor"** y comando `/coac ocultar`.
- Página del puntero reorganizada.

## 1.1 — 2026-08-04

- **Arreglado: las tres páginas de opciones se dibujaban a la vez** encima de la página de Blizzard.
  Las páginas registradas con `InterfaceOptions_AddCategory` nacen visibles y hay que ocultarlas al
  crearlas.

## 1.0 — 2026-08-04

- Primera versión. Círculo, halo, paleta de 10 colores, selector RGB, 10 formas de textura, panel de
  opciones, comandos `/coac` y atajos de teclado.
