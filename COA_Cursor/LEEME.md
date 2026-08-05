# COA Cursor

Addon de cursor para **Conquest of Azeroth / Ascension** (cliente 3.3.5a, `Interface: 30300`).

Pone un **círculo** y un **halo** de color vivo pegados al puntero, para que deje de perderse.

---

## Instalación

Copiar la carpeta `COA_Cursor` completa en:

```
C:\Ascension\Launcher\resources\ascension-live\Interface\AddOns\
```

Cerrar el cliente **del todo** y volver a abrirlo. (WoW solo escanea la carpeta `AddOns` al
arrancar: si añades una carpeta con el juego abierto, `/reload` no la ve.)

## Comandos

| Comando | Qué hace |
|---|---|
| `/coac` | abre el panel de opciones |
| `/coac on` · `/coac off` | enciende / apaga |
| `/coac toggle` | alterna |
| `/coac color 1 0 0` | color por RGB (0-1 o 0-255) |
| `/coac color verde` | color por nombre de la paleta |
| `/coac reset` | valores por defecto |

También hay un atajo asignable en **Opciones → Teclas → COA Cursor**.

## Las dos capas

1. **Círculo** — anillo grande alrededor del puntero. 10 formas, tamaño, opacidad, posición.
2. **Halo** — resplandor pegado al puntero. Mismas opciones.

Las dos comparten color: paleta de 10 colores vivos saturados, o selector RGB libre.
Cada una tiene además su desplazamiento X/Y y su modo de mezcla (ADD o BLEND).

Extras: ocultar en combate o fuera de combate, y atenuar cuando el ratón lleva un rato parado.

---

## El addon no toca el cursor del juego

Ni lo oculta, ni lo sustituye, ni llama a `SetCursor`. Solo dibuja encima. **Es imposible que te
deje sin cursor.**

### Por qué no tiñe el guantelete de Blizzard

Se intentó y se descartó el 2026-08-05, con cuatro pegas independientes:

1. La única vía para cambiar el icono del cursor es `SetCursor`, y **solo acepta ficheros BLP**.
   Se probó con un TGA transparente: el fichero estaba en disco y el cliente lo seguía registrando
   en `Logs\MissingFiles.txt` como ausente.
2. Cuando `SetCursor` no puede cargar el fichero, el cliente **pinta un cuadrado verde** de textura
   ausente en el sitio del cursor.
3. El arte del guantelete está dentro de los `.MPQ` — en disco, `Interface\` solo contiene
   `AddOns` — así que habría que escribir un extractor de MPQ.
4. Y aun con todo eso, solo se podrían ofrecer colores precocinados, no un selector RGB, y habría
   que reaplicar el cursor cada fotograma porque el cliente lo restablece al pasar por encima de
   cualquier cosa.

Cualquiera de las cuatro ya lo hunde. El módulo se retiró entero en la versión 2.0.

## Fallo conocido, inevitable

El círculo y el halo se posicionan en `OnUpdate`, es decir **un fotograma por detrás** del ratón.
A 100 FPS no se nota; a 25 en mitad de una raid, un poco sí. No tiene arreglo: no hay otra forma de
saber dónde está el ratón desde Lua.

## Ficheros

```
COA_Cursor.toc      manifiesto
COA_Cursor.lua      núcleo: seguimiento, capas, comandos
COA_Options.lua     panel de opciones (2 páginas)
Bindings.xml        atajo de teclado
media/*.tga         10 texturas
```

Las texturas son TGA 32-bit sin comprimir, 128×128, blancas con el **RGB premultiplicado por el
alfa**. Es deliberado: si el cliente ignorase el canal alfa, en modo `ADD` el negro sigue siendo
invisible y la forma se ve igual.

Probado antes de entregar con `luac5.1 -p` y un simulacro de la API 3.3.5 con lista blanca de
métodos: **51 comprobaciones, 0 fallos**.

---

*Vidales Valduerna · 2026*
