<p align="center">
  <img src="Resources/AppIcon.png" width="160" alt="Portapapeles icon">
</p>

<h1 align="center">Portapapeles 3.2</h1>

<p align="center">
  A fast, 100% local clipboard history and direct-paste manager for macOS.<br>
  Historial de portapapeles y pegado directo para macOS, 100 % local.
</p>

<p align="center">
  <a href="#english">English</a> ·
  <a href="#espanol">Español</a> ·
  <a href="https://github.com/tarsistools/portapapeles">GitHub</a> ·
  <a href="https://github.com/tarsistools/portapapeles/issues">Issues</a>
</p>

<p align="center">
  <a href="https://github.com/tarsistools/portapapeles/releases/latest"><b>⬇︎ Download for macOS · Descargar para macOS</b></a>
</p>

<p align="center">
  <img src="docs/panel.png" width="250" alt="History panel">
  <img src="docs/preferencias.png" width="330" alt="Preferences">
  <img src="docs/acerca.png" width="230" alt="About Portapapeles">
</p>

---

<a id="english"></a>

## English

### Overview

Portapapeles is a native macOS menu bar app inspired by the Windows `Win+V` clipboard history. It stores text, images and files locally, opens next to the text caret (or the mouse pointer when no caret is available), and pastes the selected item directly into the app you were using.

Built by [Tarsis Tools](https://github.com/tarsistools). Version 3.2 (Build 5).

### Features

- **Configurable global shortcut** (default `⌘⇧V`).
- **History of text, images and files** with instant search, previews and relative timestamps.
- **Caret-aware panel**: opens at the focused text insertion point; falls back to the mouse pointer.
- **Direct paste**: selecting an item copies it and sends `⌘V` to the destination app. The item remains on the clipboard, as in Windows.
- **Pinning** for items you do not want evicted, plus a configurable history limit (20–500 items).
- **Launch at login** option. The app is `LSUIElement`, so it lives in the menu bar and does not appear in the Dock.
- **Privacy-first**: ignores pasteboard data marked concealed/transient by password managers. Everything stays on this Mac; no network access.
- **About window** with links, version/build and a “Copy diagnostics” button that does not pollute the app history.
- **Automatic updates with Sparkle 2**: checks the signed appcast, verifies EdDSA signatures and can update itself automatically. “Check for Updates…” is available in the menu and in the About window.
- **Universal binary** for Intel (`x86_64`) and Apple Silicon (`arm64`).

### Accessibility permission

macOS requires **Accessibility** access for two things:

1. Sending `⌘V` automatically to the destination app.
2. Reading the focused text caret so the panel opens at the right place.

Grant it once in **System Settings → Privacy & Security → Accessibility → Portapapeles**. Without it, the app still copies the item and opens the panel at the mouse pointer; paste manually with `⌘V`.

The app is signed with a **stable local code-signing certificate**. Rebuilding with the same signing identity does not require granting Accessibility again. Keep the signing keychain and password (see [Build](#build)). If macOS keeps asking although the app appears enabled, open **Preferences → Permissions → Reset permission…**, then grant it again.

### Download and install (ready-to-use app)

**[⬇︎ Download the latest release](https://github.com/tarsistools/portapapeles/releases/latest)**

1. Download `Portapapeles-3.2.zip` from the latest release and unzip it.
2. Drag `Portapapeles.app` to `/Applications`.
3. **First launch (Gatekeeper warning).** The app is distributed without an Apple Developer account: it is signed with a local certificate, but it is **not notarized by Apple**, so macOS blocks it the first time:
   - **macOS 14 or earlier:** right-click `Portapapeles.app` → **Open** → **Open**.
   - **macOS 15 or later:** double-click it, open **System Settings → Privacy & Security**, scroll down and click **Open Anyway**, then confirm.
   - Terminal alternative: `xattr -dr com.apple.quarantine /Applications/Portapapeles.app`.
4. Open the app, press `⌘⇧V` (or click the menu bar icon) and grant **Accessibility** as described above.
5. Optional checksum: download `Portapapeles-3.2.zip.sha256` too and run `shasum -a 256 -c Portapapeles-3.2.zip.sha256` in your Downloads folder.

The release is a universal binary (Intel + Apple Silicon), requires macOS 13 or later and is about 2.5 MB. The Gatekeeper warning may appear again when you download a future release, but the Accessibility permission is preserved when releases are signed with the same local certificate.

Developers can also build the app from source (see [Build](#build)). If you use a menu bar manager that hides status items (Bartender, Hidden Bar, etc.), the icon may be hidden. The shortcut still works, or you can open the panel with:

```bash
open "/Applications/Portapapeles.app" --args --show-history
```

### Build

Requirements: macOS 13+, Apple Command Line Tools (`xcode-select --install`), and the system `openssl`/`python3` used to create the local signing identity.

```bash
./build.sh
open "dist/Portapapeles.app"
```

`build.sh` compiles a universal AppKit app, regenerates `Resources/AppIcon.icns` from `Resources/AppIcon.png` using `sips` and `iconutil`, copies the icon into `Contents/Resources/`, signs the bundle and produces `dist/Portapapeles.app`.

The first build creates a **local signing identity** and reuses it on every subsequent build:

- Keychain: `~/Library/Keychains/Portapapeles.keychain-db`
- Password: `~/Library/Application Support/PortapapelesSigning/password`

Keep both if you want macOS to preserve the Accessibility permission across rebuilds. They are not part of the repository.

> The app is signed locally with a self-signed certificate and is **not notarized**. Public releases use this local signing identity, so Gatekeeper shows the first-launch warning described in [Download and install](#download-and-install-ready-to-use-app). Local builds run normally.

The app is written in Objective-C with AppKit and compiled with `clang`; Xcode and SwiftPM are not required.

### Publishing a release

Build the app locally with the stable signing identity, then package the universal bundle and its checksum:

```bash
./build.sh
ditto -c -k --keepParent "dist/Portapapeles.app" "dist/Portapapeles-3.2.zip"
(cd dist && shasum -a 256 Portapapeles-3.2.zip > Portapapeles-3.2.zip.sha256)
```

Create a GitHub Release (for example `v3.2`), attach `Portapapeles-3.2.zip` and `Portapapeles-3.2.zip.sha256`, and paste the same Gatekeeper and Accessibility notes in the release description. Replace `3.2` with the new version. `dist/` is excluded from Git. Keep the signing keychain and password safe: releases signed with the same identity preserve the Accessibility permission of users who already installed the app.

### Shortcuts

| Key | Action |
| --- | --- |
| ↑ / ↓ | Move through history |
| ↩ | Paste selected item |
| ⌘1…⌘9 | Paste item at that position |
| ⌘P | Pin / unpin |
| ⌘⌫ | Delete item (empty search) |
| Esc | Close |

Right-click an item to paste as plain text, pin it or delete it.

### Data and privacy

```
~/Library/Application Support/Portapapeles/history.json
~/Library/Application Support/Portapapeles/images/
~/Library/Preferences/com.local.portapapeles.plist
```

Delete the first folder to reset the history. The only network traffic is the Sparkle update check against GitHub (`raw.githubusercontent.com` and Releases) and the download of a new version when accepted. Clipboard data never leaves your Mac. The “Copy diagnostics” button copies only: app version/build, macOS version, CPU architecture and Accessibility state.

### Uninstall

```bash
rm -rf "$HOME/Library/Application Support/Portapapeles"
rm -f "$HOME/Library/LaunchAgents/com.local.portapapeles.launcher.plist"
defaults delete com.local.portapapeles 2>/dev/null
tccutil reset Accessibility com.local.portapapeles 2>/dev/null
```

Optionally remove the local signing identity:

```bash
security delete-keychain "$HOME/Library/Keychains/Portapapeles.keychain-db" 2>/dev/null
rm -rf "$HOME/Library/Application Support/PortapapelesSigning"
```

Then remove Portapapeles from **System Settings → Privacy & Security → Accessibility**.

### Links

- Website: <https://tarsis-tools-web.tarsistools.workers.dev/>
- Repository: <https://github.com/tarsistools/portapapeles>
- Releases / downloads: <https://github.com/tarsistools/portapapeles/releases/latest>
- Issues: <https://github.com/tarsistools/portapapeles/issues>

---

<a id="espanol"></a>

## Español

### Descripción

Portapapeles es una app nativa de macOS para la barra de menús, inspirada en el historial del portapapeles de Windows (`Win+V`). Guarda texto, imágenes y archivos en local, abre junto al punto de inserción de texto (o junto al puntero si no hay caret) y pega directamente en la app que estabas usando el elemento elegido.

Desarrollada por [Tarsis Tools](https://github.com/tarsistools). Versión 3.2 (Build 5).

### Funciones

- **Atajo global configurable** (`⌘⇧V` por defecto).
- **Historial de texto, imágenes y archivos** con búsqueda instantánea, vistas previas y fechas relativas.
- **Panel junto al caret**: aparece en el punto de inserción de la app activa; si no se puede leer, usa el puntero del ratón.
- **Pegado directo**: al elegir un elemento se copia y se envía `⌘V` a la app de destino. El elemento sigue en el portapapeles, como en Windows.
- **Fijar elementos** para que no se borren, y límite de historial configurable (20–500).
- **Inicio al arrancar sesión** opcional. La app es `LSUIElement`: vive en la barra de menús y no aparece en el Dock.
- **Privacidad**: ignora los datos marcados como confidenciales o temporales por gestores de contraseñas. Todo se queda en este Mac; sin conexión a internet.
- **Ventana Acerca de** con enlaces, versión/build y un botón “Copiar info de diagnóstico” que no ensucia el historial de la app.
- **Actualizaciones automáticas con Sparkle 2**: comprueba el appcast firmado, verifica las firmas EdDSA y puede actualizarse sola. «Buscar actualizaciones…» está en el menú y en la ventana Acerca de.
- **Binario universal** para Intel (`x86_64`) y Apple Silicon (`arm64`).

### Permiso de Accesibilidad

macOS exige **Accesibilidad** para dos cosas:

1. Enviar `⌘V` automáticamente a la app de destino.
2. Leer el caret del campo de texto para colocar el panel en el lugar correcto.

Concédelo una vez en **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad → Portapapeles**. Si no lo concedes, la app copia igualmente el elemento y abre el panel junto al ratón; puedes pegar con `⌘V`.

La app se firma con un **certificado local estable**. Al recompilar con la misma identidad de firma no hay que volver a conceder Accesibilidad. Conserva el llavero y la contraseña de firma (ver [Compilación](#compilacion)). Si macOS sigue pidiendo el permiso aunque la app aparezca activada, abre **Preferencias → Permisos → Restablecer permiso…** y vuelve a concederlo.

### Descarga e instalación (app lista para usar)

**[⬇︎ Descargar la última versión](https://github.com/tarsistools/portapapeles/releases/latest)**

1. Descarga `Portapapeles-3.2.zip` de la última Release y descomprímelo.
2. Arrastra `Portapapeles.app` a `/Applications`.
3. **Primera apertura (aviso de Gatekeeper).** La app se distribuye sin cuenta de Apple Developer: está firmada con un certificado local, pero **no está notarizada por Apple**, así que macOS la bloquea la primera vez:
   - **macOS 14 o anterior:** clic derecho sobre `Portapapeles.app` → **Abrir** → **Abrir**.
   - **macOS 15 o posterior:** doble clic, abre **Ajustes del Sistema → Privacidad y seguridad**, baja hasta abajo y pulsa **Abrir de todos modos**, y confirma.
   - Alternativa desde Terminal: `xattr -dr com.apple.quarantine /Applications/Portapapeles.app`.
4. Abre la app, pulsa `⌘⇧V` (o haz clic en el icono de la barra de menús) y concede **Accesibilidad** como se explica arriba.
5. Comprobación opcional: descarga también `Portapapeles-3.2.zip.sha256` y ejecuta `shasum -a 256 -c Portapapeles-3.2.zip.sha256` en la carpeta Descargas.

La Release es un binario universal (Intel + Apple Silicon), requiere macOS 13 o superior y ocupa unos 2,5 MB. El aviso de Gatekeeper puede volver a aparecer al descargar una versión futura, pero el permiso de Accesibilidad se conserva si las versiones se firman con el mismo certificado local.

Los desarrolladores también pueden compilar la app desde el código (ver [Compilación](#compilacion)). Si usas una utilidad que oculta los iconos de la barra de menús (Bartender, Hidden Bar, etc.), el icono puede no verse. El atajo sigue funcionando, y también puedes abrir el panel con:

```bash
open "/Applications/Portapapeles.app" --args --show-history
```

<a id="compilacion"></a>

### Compilación

Requisitos: macOS 13 o superior, Command Line Tools de Apple (`xcode-select --install`) y `openssl`/`python3` del sistema para crear la identidad de firma local.

```bash
./build.sh
open "dist/Portapapeles.app"
```

`build.sh` compila una app universal de AppKit, regenera `Resources/AppIcon.icns` a partir de `Resources/AppIcon.png` con `sips` e `iconutil`, copia el icono a `Contents/Resources/`, firma el bundle y genera `dist/Portapapeles.app`.

La primera compilación crea una **identidad de firma local** y la reutiliza en las siguientes:

- Llavero: `~/Library/Keychains/Portapapeles.keychain-db`
- Contraseña: `~/Library/Application Support/PortapapelesSigning/password`

Conserva ambos si quieres que macOS mantenga el permiso de Accesibilidad al recompilar. No forman parte del repositorio.

> La app se firma en local con un certificado autofirmado y **no está notarizada**. Las Releases públicas usan esta identidad de firma local, así que Gatekeeper muestra el aviso de primera apertura descrito en [Descarga e instalación](#descarga-e-instalación-app-lista-para-usar). Las compilaciones locales se ejecutan sin problema.

El proyecto está escrito en Objective-C con AppKit y se compila con `clang`; no necesita Xcode ni SwiftPM.

### Publicar una Release

Compila la app en local con la identidad de firma estable, empaqueta el bundle universal y genera su suma de comprobación:

```bash
./build.sh
ditto -c -k --keepParent "dist/Portapapeles.app" "dist/Portapapeles-3.2.zip"
(cd dist && shasum -a 256 Portapapeles-3.2.zip > Portapapeles-3.2.zip.sha256)
```

Crea una Release de GitHub (por ejemplo `v3.2`), adjunta `Portapapeles-3.2.zip` y `Portapapeles-3.2.zip.sha256`, y copia en la descripción las mismas notas de Gatekeeper y Accesibilidad. Sustituye `3.2` por la nueva versión. `dist/` está excluido de Git. Conserva el llavero y la contraseña de firma: las Releases firmadas con la misma identidad mantienen el permiso de Accesibilidad de los usuarios que ya tengan la app instalada.

### Atajos

| Tecla | Acción |
| --- | --- |
| ↑ / ↓ | Navegar por el historial |
| ↩ | Pegar el elemento seleccionado |
| ⌘1…⌘9 | Pegar el elemento en esa posición |
| ⌘P | Fijar / desfijar |
| ⌘⌫ | Eliminar el elemento (búsqueda vacía) |
| Esc | Cerrar |

Clic derecho sobre un elemento para pegar como texto sin formato, fijarlo o eliminarlo.

### Datos y privacidad

```
~/Library/Application Support/Portapapeles/history.json
~/Library/Application Support/Portapapeles/images/
~/Library/Preferences/com.local.portapapeles.plist
```

Borra la primera carpeta para restablecer el historial. La única conexión de red es la comprobación de actualizaciones de Sparkle contra GitHub (`raw.githubusercontent.com` y Releases) y la descarga de una versión nueva si la aceptas. Los datos del portapapeles nunca salen de tu Mac. El botón “Copiar info de diagnóstico” copia solo: versión/build de la app, versión de macOS, arquitectura y estado de Accesibilidad.

### Desinstalación

```bash
rm -rf "$HOME/Library/Application Support/Portapapeles"
rm -f "$HOME/Library/LaunchAgents/com.local.portapapeles.launcher.plist"
defaults delete com.local.portapapeles 2>/dev/null
tccutil reset Accessibility com.local.portapapeles 2>/dev/null
```

Opcionalmente, elimina la identidad de firma local:

```bash
security delete-keychain "$HOME/Library/Keychains/Portapapeles.keychain-db" 2>/dev/null
rm -rf "$HOME/Library/Application Support/PortapapelesSigning"
```

Después, elimina Portapapeles de **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad**.

### Enlaces

- Web: <https://tarsis-tools-web.tarsistools.workers.dev/>
- Repositorio: <https://github.com/tarsistools/portapapeles>
- Releases / descargas: <https://github.com/tarsistools/portapapeles/releases/latest>
- Problemas: <https://github.com/tarsistools/portapapeles/issues>

---

© 2026 Tarsis Tools. Todos los derechos reservados. / All rights reserved.
