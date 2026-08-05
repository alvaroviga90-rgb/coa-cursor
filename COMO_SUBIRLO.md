# Cómo subirlo a GitHub

El repo ya está montado: historial hecho, tag `v2.0` puesto, árbol limpio. Solo falta el remoto.

## 1. Descomprimir

Descomprime `coa-cursor-repo.tar.gz` donde quieras tenerlo. Dentro va la carpeta `coa-cursor/` con
su `.git` incluido — **no hagas `git init`**, ya está hecho.

## 2. Crear el repo vacío en GitHub

En github.com → **New repository**:

- **Nombre:** `coa-cursor`
- **Visibilidad:** Público
- **NO marques** «Add a README», ni `.gitignore`, ni licencia. El repo ya los trae y si GitHub crea
  los suyos tendrás que resolver un conflicto de entrada.

## 3. Empujar

Desde dentro de la carpeta `coa-cursor`:

```sh
git remote add origin https://github.com/TU_USUARIO/coa-cursor.git
git branch -M main
git push -u origin main
git push origin v1.3
```

Si te pide contraseña, GitHub ya no acepta la de la cuenta: usa un **token personal**
(Settings → Developer settings → Personal access tokens → Fine-grained, permiso *Contents: Read and
write* sobre ese repo) y pégalo como contraseña.

## 4. Publicar la release

En el repo → **Releases** → **Draft a new release**:

- **Tag:** `v2.0` (ya existe, sale en el desplegable)
- **Título:** `COA Cursor v2.0`
- **Descripción:** copia la sección `## 2.0` de `CHANGELOG.md`
- **Adjunta** `COA_Cursor-v2.0.zip` — ese es el fichero que descargará la gente. El `.gitignore`
  excluye los `.zip` a propósito: el paquete se adjunta a la release, no se versiona.

Con eso, el enlace `../../releases` del README ya lleva a algún sitio.

## 5. Opcional pero recomendable

- En **About** (arriba a la derecha del repo): descripción corta y topics
  `wow` `addon` `wotlk` `335a` `ascension` `conquest-of-azeroth` `lua`.
- Activa **GitHub Pages** desde la rama `main`, carpeta `/docs`, y la guía queda publicada en
  `https://TU_USUARIO.github.io/coa-cursor/guia.html`. Ese es el enlace bonito para el Discord.

---

## Qué hay dentro

```
COA_Cursor/            el addon (esto es lo que se copia a Interface\AddOns)
docs/guia.html         la guía, autocontenida
docs/img/              las capturas
tools/make_textures.py genera las texturas TGA
tools/make_guide.py    genera la guía
tools/test_coa_cursor.lua  banco de pruebas (84 comprobaciones)
CHANGELOG.md  LICENSE  README.md  .gitignore
```

Para regenerar cosas:

```sh
python3 tools/make_textures.py             # texturas
python3 tools/make_guide.py                # guia
luac5.1 -p COA_Cursor/*.lua                # sintaxis
lua5.1 tools/test_coa_cursor.lua COA_Cursor  # pruebas
```
