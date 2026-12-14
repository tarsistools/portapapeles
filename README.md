<p align="center">
  <img src="Resources/AppIcon.png" width="160" alt="Portapapeles icon">
</p>

<h1 align="center">Portapapeles 3.0</h1>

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
  <img src="docs/panel.png" width="250" alt="History panel">
  <img src="docs/preferencias.png" width="330" alt="Preferences">
  <img src="docs/acerca.png" width="230" alt="About Portapapeles">
</p>

---

<a id="english"></a>

## English

### Overview

Portapapeles is a native macOS menu bar app inspired by the Windows `Win+V` clipboard history. It stores text, images and files locally, opens next to the text caret (or the mouse pointer when no caret is available), and pastes the selected item directly into the app you were using.

Built by [Tarsis Tools](https://github.com/tarsistools). Version 3.0 (Build 3).

### Features

- **Configurable global shortcut** (default `⌘⇧V`).
- **History of text, images and files** with instant search, previews and relative timestamps.
- **Caret-aware panel**: opens at the focused text insertion point; falls back to the mouse pointer.
- **Direct paste**: selecting an item copies it and sends `⌘V` to the destination app. The item remains on the clipboard, as in Windows.
- **Pinning** for items you do not want evicted, plus a configurable history limit (20–500 items).
- **Launch at login** option. The app is `LSUIElement`, so it lives in the menu bar and does not appear in the Dock.
- **Privacy-first**: ignores pasteboard data marked concealed/transient by password managers. Everything stays on this Mac; no network access.
- **About window** with links, version/build and a “Copy diagnostics” button that does not pollute the app history.
- **Universal binary** for Intel (`x86_64`) and Apple Silicon (`arm64`).

### Accessibility permission

macOS requires **Accessibility** access for two things:

1. Sending `⌘V` automatically to the destination app.
2. Reading the focused text caret so the panel opens at the right place.

Grant it once in **System Settings → Privacy & Security → Accessibility → Portapapeles**. Without it, the app still copies the item and opens the panel at the mouse pointer; paste manually with `⌘V`.

The app is signed with a **stable local code-signing certificate**. Rebuilding with the same signing identity does not require granting Accessibility again. Keep the signing keychain and password (see [Build](#build)). If macOS keeps asking although the app appears enabled, open **Preferences → Permissions → Reset permission…**, then grant it again.

### Install

1. Build the app (see below) or open the provided `dist/Portapapeles.app`.
2. Drag `Portapapeles.app` to `/Applications` and launch it.
3. Press `⌘⇧V` or click the menu bar icon.

If you use a menu bar manager that hides status items (Bartender, Hidden Bar, etc.), the icon may be hidden. The shortcut still works, or you can open the panel with:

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

> The app is signed locally with a self-signed certificate and is **not notarized**. If you redistribute the `.app` over the internet, Gatekeeper may warn about an unidentified developer. Local builds run normally.

The app is written in Objective-C with AppKit and compiled with `clang`; Xcode and SwiftPM are not required.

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

Delete the first folder to reset the history. The app never sends data anywhere. The “Copy diagnostics” button copies only: app version/build, macOS version, CPU architecture and Accessibility state.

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

- Repository: <https://github.com/tarsistools/portapapeles>
- Issues: <https://github.com/tarsistools/portapapeles/issues>

---

<a id="espanol"></a>

## Español

### Descripción

Portapapeles es una app nativa de macOS para la barra de menús, inspirada en el historial del portapapeles de Windows (`Win+V`). Guarda texto, imágenes y archivos en local, abre junto al punto de inserción de texto (o junto al puntero si no hay caret) y pega directamente en la app que estabas usando el elemento elegido.

Desarrollada por [Tarsis Tools](https://github.com/tarsistools). Versión 3.0 (Build 3).

### Funciones

- **Atajo global configurable** (`⌘⇧V` por defecto).
- **Historial de texto, imágenes y archivos** con búsqueda instantánea, vistas previas y fechas relativas.
- **Panel junto al caret**: aparece en el punto de inserción de la app activa; si no se puede leer, usa el puntero del ratón.
- **Pegado directo**: al elegir un elemento se copia y se envía `⌘V` a la app de destino. El elemento sigue en el portapapeles, como en Windows.
- **Fijar elementos** para que no se borren, y límite de historial configurable (20–500).
- **Inicio al arrancar sesión** opcional. La app es `LSUIElement`: vive en la barra de menús y no aparece en el Dock.
- **Privacidad**: ignora los datos marcados como confidenciales o temporales por gestores de contraseñas. Todo se queda en este Mac; sin conexión a internet.
- **Ventana Acerca de** con enlaces, versión/build y un botón “Copiar info de diagnóstico” que no ensucia el historial de la app.
- **Binario universal** para Intel (`x86_64`) y Apple Silicon (`arm64`).

### Permiso de Accesibilidad

macOS exige **Accesibilidad** para dos cosas:

1. Enviar `⌘V` automáticamente a la app de destino.
2. Leer el caret del campo de texto para colocar el panel en el lugar correcto.

Concédelo una vez en **Ajustes del Sistema → Privacidad y seguridad → Accesibilidad → Portapapeles**. Si no lo concedes, la app copia igualmente el elemento y abre el panel junto al ratón; puedes pegar con `⌘V`.

La app se firma con un **certificado local estable**. Al recompilar con la misma identidad de firma no hay que volver a conceder Accesibilidad. Conserva el llavero y la contraseña de firma (ver [Compilación](#compilacion)). Si macOS sigue pidiendo el permiso aunque la app aparezca activada, abre **Preferencias → Permisos → Restablecer permiso…** y vuelve a concederlo.

### Instalación

1. Compila la app (ver abajo) o abre `dist/Portapapeles.app`.
2. Arrastra `Portapapeles.app` a `/Applications` y ábrela.
3. Pulsa `⌘⇧V` o haz clic en el icono de la barra de menús.

Si usas una utilidad que oculta los iconos de la barra de menús (Bartender, Hidden Bar, etc.), el icono puede no verse. El atajo sigue funcionando, y también puedes abrir el panel con:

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

> La app se firma en local con un certificado autofirmado y **no está notarizada**. Si distribuyes el `.app` por internet, Gatekeeper puede mostrar un aviso de desarrollador no identificado. Las compilaciones locales se ejecutan sin problema.

El proyecto está escrito en Objective-C con AppKit y se compila con `clang`; no necesita Xcode ni SwiftPM.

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

Borra la primera carpeta para restablecer el historial. La app no envía datos a ningún sitio. El botón “Copiar info de diagnóstico” copia solo: versión/build de la app, versión de macOS, arquitectura y estado de Accesibilidad.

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

- Repositorio: <https://github.com/tarsistools/portapapeles>
- Problemas: <https://github.com/tarsistools/portapapeles/issues>

---

© 2026 Tarsis Tools. Todos los derechos reservados. / All rights reserved.
