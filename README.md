# COA Cursor

Addon de cursor para **Conquest of Azeroth** (Ascension WoW, cliente 3.3.5a · `Interface: 30300`).

Pone un **círculo** y un **halo** de color vivo pegados al puntero, para dejar de buscarlo en medio
de una raid. No toca el cursor del juego: solo dibuja alrededor.

<p align="center">
  <img src="docs/img/anillo.png" width="280" alt="Círculo amarillo alrededor del cursor">
</p>

**[Guía de uso con capturas →](docs/guia.html)**

---

## Instalación

1. Descarga el ZIP de la [última release](../../releases).
2. Copia la carpeta `COA_Cursor` dentro de:
   ```
   <tu cliente>\Interface\AddOns\
   ```
   En una instalación normal de Ascension eso es
   `C:\Ascension\Launcher\resources\ascension-live\Interface\AddOns\`.
3. **Cierra el cliente del todo y vuelve a abrirlo.** WoW solo escanea `AddOns` al arrancar: si
   añades la carpeta con el juego abierto, `/reload` no la ve.

## Uso

`/coac` abre el panel. También está en **Opciones → Interfaz → AddOns → COA Cursor**, con dos
páginas: la principal y *Avanzado*.

| Comando | Qué hace |
|---|---|
| `/coac` | abre el panel |
| `/coac on` · `/coac off` | enciende / apaga |
| `/coac toggle` | alterna |
| `/coac color 1 0 0` | color por RGB (0–1 o 0–255) |
| `/coac color verde` | color por nombre de la paleta |
| `/coac reset` | valores por defecto |

Un atajo asignable en **Opciones → Teclas → COA Cursor**.

## Qué hace, capa por capa

| Capa | Qué es |
|---|---|
| **Círculo** | anillo grande alrededor del puntero, 10 formas |
| **Halo** | resplandor pegado al puntero, mismas 10 formas |

Las dos comparten color: paleta de 10 colores saturados o selector RGB libre. Cada capa tiene su
tamaño, opacidad, desplazamiento y modo de mezcla (ADD/BLEND).

Extras: ocultar en combate o fuera de combate, y atenuar cuando el ratón lleva un rato parado.

---

## Notas técnicas — lo que se midió construyéndolo

Este addon salió de un cliente concreto, midiendo en vez de asumiendo. Lo que se aprendió, por si le
sirve a alguien que toque la interfaz de 3.3.5:

**El cliente documenta su propia API.** `Interface\AddOns\APIDocumentation\Documentation\*.lua` lista
funciones, argumentos y devoluciones. Es más fiable que cualquier wiki para saber si algo existe en
este cliente.

**El cliente te dice qué texturas no ha podido cargar.** `Logs\MissingFiles.txt` registra cada ruta
que falló. Es un verificador gratis: si tu `.tga` sale ahí, no cargó. Detalle útil — el cliente
prueba `.blp` primero y cae a `.tga`, así que ver tu `.blp` listado como ausente es normal.

**Formato de textura que funciona:** TGA de 32 bits sin comprimir (tipo 2), descriptor `0x20`,
lados potencia de dos. El canal alfa se respeta. Las de aquí van con el **RGB premultiplicado por el
alfa**, para que en modo `ADD` la forma se vea bien aunque el alfa se ignorase.

**No se puede recolorear el cursor del juego desde un addon.** Se intentó y se descartó, por cuatro
razones independientes: `SetCursor` es la única vía y solo acepta ficheros **BLP** (un TGA
transparente que estaba en disco seguía saliendo en `MissingFiles.txt` como ausente); cuando
`SetCursor` no puede cargar el fichero el cliente pinta un **cuadrado verde**; el arte del guantelete
vive dentro de los `.MPQ`, así que haría falta un extractor; y aun así solo darían colores
precocinados, no un selector RGB, reaplicando el cursor cada fotograma porque el cliente lo
restablece al pasar por encima de cualquier cosa. Retirado en la v2.0.

**Las páginas de `InterfaceOptions_AddCategory` nacen visibles.** Si no las ocultas con `:Hide()` al
crearlas, se dibujan todas a la vez encima de la página de Blizzard.

## Limitación que no tiene arreglo

Halo y círculo se posicionan en `OnUpdate`, o sea **un fotograma por detrás** del ratón. Con
`gxCursor "0"` (cursor por software) el propio cursor del juego también va por fotograma y la
diferencia es mínima, pero a FPS bajos se nota. No hay otra forma de leer la posición del ratón
desde Lua.

## Desarrollo

```
COA_Cursor/            el addon (esto es lo que se copia a Interface\AddOns)
tools/make_textures.py genera las texturas TGA
tools/test_coa_cursor.lua  banco de pruebas con simulacro de la API 3.3.5
tools/make_guide.py    genera la guía
docs/guia.html         guía de uso con capturas
```

Las pruebas corren fuera del juego:

```sh
luac5.1 -p COA_Cursor/*.lua          # sintaxis
lua5.1 tools/test_coa_cursor.lua COA_Cursor   # 51 comprobaciones
```

El simulacro tiene **lista blanca de métodos**: si el addon llama a algo que no está en la lista de
API de 3.3.5, la prueba peta en vez de pasar en silencio. Una de las comprobaciones cuenta las
llamadas a `SetCursor` y `ResetCursor` en toda la sesión y exige que sean **cero**.

Eso valida la lógica, no el render. Todos los fallos reales que ha tenido este addon los cazó el
juego, no las pruebas.

## Licencia

MIT. Ver [LICENSE](LICENSE).

---

*Hecho por **Vidales Valduerna** · 2026*
