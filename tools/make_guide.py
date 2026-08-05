#!/usr/bin/env python3
"""Construye docs/guia.html: una sola pagina autocontenida, con las capturas
incrustadas como data URLs. Sin CSS ni JS externos, sin dependencias."""
import base64, os

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMG = os.path.join(REPO, "docs", "img")


def data_url(name):
    mime = "image/jpeg" if name.endswith((".jpg", ".jpeg")) else "image/png"
    with open(os.path.join(IMG, name), "rb") as fh:
        return "data:%s;base64,%s" % (mime, base64.b64encode(fh.read()).decode())


CSS = """
*{box-sizing:border-box;margin:0;padding:0}
body{
  background:#0f0e0c;color:#d8d2c8;
  font:16.5px/1.7 -apple-system,BlinkMacSystemFont,"Segoe UI",Roboto,Helvetica,Arial,sans-serif;
  padding:0 20px 72px;
}
.wrap{max-width:720px;margin:0 auto}
header{padding:64px 0 28px}
h1{font-size:2.6rem;letter-spacing:-.03em;color:#f4ecdc;font-weight:700;line-height:1.1}
.sub{font-size:1.12rem;color:#a09789;margin-top:14px}
h2{font-size:1.28rem;color:#e9c76e;margin:52px 0 6px;font-weight:650;letter-spacing:-.01em}
p{margin:14px 0}
ul{margin:14px 0 14px 20px}
li{margin:7px 0}
strong{color:#f4ecdc}
code{
  background:#1b1815;color:#e9c76e;padding:2px 7px;border-radius:5px;
  font:.86em ui-monospace,SFMono-Regular,Menlo,Consolas,monospace;
}
figure{margin:26px 0}
figure img{max-width:100%;height:auto;display:block;border-radius:10px;border:1px solid #292521}
figcaption{color:#7a7268;font-size:.87rem;margin-top:9px}
table{border-collapse:collapse;width:100%;margin:18px 0;font-size:.95rem}
td{padding:9px 0;border-bottom:1px solid #232019;vertical-align:top}
td:first-child{width:200px;white-space:nowrap}
.note{
  background:#191510;border-left:3px solid #e9c76e;border-radius:0 6px 6px 0;
  padding:14px 18px;margin:22px 0;
}
.note p{margin:0}
.note + .note{margin-top:12px}
footer{margin-top:64px;padding-top:24px;border-top:1px solid #232019;color:#6a625a;font-size:.88rem}
"""

BODY = """
<header>
  <h1>COA Cursor</h1>
  <p class="sub">Un c&iacute;rculo y un halo de color vivo pegados al puntero, para dejar de
  buscarlo. Para Conquest of Azeroth.</p>
</header>

<figure>
  <img src="{anillo}" alt="C&iacute;rculo amarillo alrededor del cursor">
</figure>

<h2>Qu&eacute; hace</h2>
<p>Dibuja dos cosas que siguen al rat&oacute;n. Puedes usar las dos, o solo una.</p>
<ul>
  <li><strong>El c&iacute;rculo</strong> &mdash; el anillo grande. Es el que ves de reojo cuando el
  puntero se te ha ido a la otra punta de la pantalla.</li>
  <li><strong>El halo</strong> &mdash; el resplandor pegado al guantelete. M&aacute;s discreto, para
  saber d&oacute;nde est&aacute; sin que te tape medio combate.</li>
</ul>
<p>Los dos comparten color: diez en la paleta, o el que te d&eacute; la gana con el selector RGB. Y
diez formas cada uno: resplandores, anillos de tres grosores, un punto s&oacute;lido y dos cruces de
punter&iacute;a.</p>

<figure>
  <img src="{cursores}" alt="Cuatro combinaciones de forma y color">
  <figcaption>Cuatro combinaciones. El cursor del juego no se toca: solo se dibuja alrededor.</figcaption>
</figure>

<h2>Instalar</h2>
<ul>
  <li>Descomprime el ZIP.</li>
  <li>Copia la carpeta <code>COA_Cursor</code> dentro de
  <code>...\\ascension-live\\Interface\\AddOns\\</code></li>
  <li>Cierra el juego y vuelve a abrirlo.</li>
</ul>

<div class="note">
  <p><strong>El <code>/reload</code> no vale aqu&iacute;.</strong> WoW mira esa carpeta solo al
  arrancar, as&iacute; que si copias el addon con el juego abierto no aparece. Cierra y abre.</p>
</div>

<h2>Configurar</h2>
<p>Escribe <code>/coac</code>, o entra por <strong>Opciones &rarr; Interfaz &rarr; AddOns &rarr; COA
Cursor</strong>.</p>

<figure>
  <img src="{panel}" alt="Panel de opciones de COA Cursor">
  <figcaption>Los cuadraditos de forma salen ya pintados del color elegido, as&iacute; que eliges
  mirando en vez de leyendo.</figcaption>
</figure>

<p>En la p&aacute;gina principal est&aacute;n color, forma, tama&ntilde;o y opacidad de cada capa.
En <strong>Avanzado</strong> hay cuatro cosas m&aacute;s:</p>
<ul>
  <li><strong>Desplazamiento X e Y.</strong> El punto de referencia es la punta del dedo del
  guantelete, no su centro. Por eso de f&aacute;brica van corridos: para que el halo caiga sobre el
  guante y no sobre el dedo.</li>
  <li><strong>ADD o BLEND.</strong> ADD suma luz y se ve m&aacute;s vivo sobre fondo oscuro. BLEND
  es opacidad de toda la vida.</li>
  <li><strong>Ocultar en combate</strong>. O al rev&eacute;s: ocultarlo mientras no peleas.</li>
  <li><strong>Atenuar con el rat&oacute;n quieto</strong>, con su temporizador.</li>
</ul>

<h2>Comandos</h2>
<table>
  <tr><td><code>/coac</code></td><td>abre el panel</td></tr>
  <tr><td><code>/coac off</code></td><td>lo apaga</td></tr>
  <tr><td><code>/coac on</code></td><td>lo enciende</td></tr>
  <tr><td><code>/coac color 1 0 0</code></td><td>color por RGB, en 0&ndash;1 o en 0&ndash;255</td></tr>
  <tr><td><code>/coac color verde</code></td><td>color por nombre de la paleta</td></tr>
  <tr><td><code>/coac reset</code></td><td>lo devuelve todo a f&aacute;brica</td></tr>
</table>
<p>Tambi&eacute;n hay un atajo asignable en <strong>Opciones &rarr; Teclas &rarr; COA Cursor</strong>.</p>

<h2>Dos cosas que conviene saber</h2>

<div class="note">
  <p><strong>No toca el cursor del juego.</strong> Ni lo oculta, ni lo cambia, ni lo mueve. Solo
  dibuja alrededor. No puede dejarte sin puntero.</p>
</div>

<div class="note">
  <p><strong>Va un fotograma por detr&aacute;s del rat&oacute;n.</strong> A 100 FPS no lo notas; a
  25 en mitad de una raid, un poco s&iacute;. No tiene arreglo: desde un addon no hay otra forma de
  saber d&oacute;nde est&aacute; el puntero.</p>
</div>

<h2>Si no aparece</h2>
<p>Casi siempre es que lo copiaste con el juego abierto: cierra el cliente del todo y vuelve a
entrar. Si sigue sin salir, mira que la ruta acabe en
<code>Interface\\AddOns\\COA_Cursor\\</code> y no en
<code>Interface\\AddOns\\COA_Cursor\\COA_Cursor\\</code>, que es lo que sale al descomprimir con
prisa.</p>

<footer>
  <p>COA Cursor v2.0 &middot; Conquest of Azeroth, cliente 3.3.5a &middot; licencia MIT<br>
  <strong>Vidales Valduerna</strong>, 2026</p>
</footer>
"""


def main():
    html = ('<!DOCTYPE html>\n<html lang="es">\n<head>\n'
            '<meta charset="utf-8">\n'
            '<meta name="viewport" content="width=device-width,initial-scale=1">\n'
            '<title>COA Cursor &mdash; guía</title>\n'
            '<style>%s</style>\n</head>\n<body>\n<div class="wrap">\n%s\n</div>\n</body>\n</html>\n'
            ) % (CSS, BODY.format(
                anillo=data_url("anillo.png"),
                cursores=data_url("cursores.png"),
                panel=data_url("panel.jpg"),
            ))

    out = os.path.join(REPO, "docs", "guia.html")
    with open(out, "w", encoding="utf-8") as fh:
        fh.write(html)
    print("%s  %d KB" % (out, os.path.getsize(out) // 1024))


if __name__ == "__main__":
    main()
