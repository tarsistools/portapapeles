#!/bin/bash
# Compila Portapapeles y crea dist/Portapapeles.app (Intel + Apple Silicon)
set -euo pipefail
cd "$(dirname "$0")"

APP_NAME="Portapapeles"
BUILD_DIR="build"
APP_DIR="dist/${APP_NAME}.app"

SIGN_IDENTITY="Portapapeles Local Signing"
SIGN_KEYCHAIN="$HOME/Library/Keychains/Portapapeles.keychain-db"
SIGN_DIR="$HOME/Library/Application Support/PortapapelesSigning"
SIGN_PASSWORD_FILE="$SIGN_DIR/password"

prepare_signing_identity() {
    mkdir -p "$SIGN_DIR"
    chmod 700 "$SIGN_DIR"

    local password=""
    if [ -f "$SIGN_PASSWORD_FILE" ]; then
        password="$(cat "$SIGN_PASSWORD_FILE")"
    fi
    if [ -z "$password" ]; then
        password="$(openssl rand -hex 24)"
        printf '%s' "$password" > "$SIGN_PASSWORD_FILE"
        chmod 600 "$SIGN_PASSWORD_FILE"
    fi

    # Si el llavero existe pero la contraseña ya no coincide, se recrea.
    if [ -f "$SIGN_KEYCHAIN" ]; then
        if ! security unlock-keychain -p "$password" "$SIGN_KEYCHAIN" >/dev/null 2>&1; then
            rm -f "$SIGN_KEYCHAIN"
        fi
    fi

    if [ ! -f "$SIGN_KEYCHAIN" ]; then
        security create-keychain -p "$password" "$SIGN_KEYCHAIN" >/dev/null
        security set-keychain-settings -lut 21600 "$SIGN_KEYCHAIN" >/dev/null
        chmod 600 "$SIGN_KEYCHAIN"
    fi
    security unlock-keychain -p "$password" "$SIGN_KEYCHAIN" >/dev/null

    # codesign necesita ver el llavero en la lista de búsqueda del usuario.
    python3 - "$SIGN_KEYCHAIN" <<'PY'
import subprocess
import sys

target = sys.argv[1]
output = subprocess.check_output(
    ["/usr/bin/security", "list-keychains", "-d", "user"], text=True
)
paths = [line.strip().strip('"') for line in output.splitlines() if line.strip()]
if target not in paths:
    subprocess.run(
        ["/usr/bin/security", "list-keychains", "-d", "user", "-s", target, *paths],
        check=True,
        stdout=subprocess.DEVNULL,
    )
PY

    # La identidad ya existe: reutilizarla (así TCC conserva el permiso).
    if security find-certificate -c "$SIGN_IDENTITY" "$SIGN_KEYCHAIN" >/dev/null 2>&1; then
        return 0
    fi

    local tmpdir
    tmpdir="$(mktemp -d)"
    cat > "$tmpdir/config.cnf" <<'EOF'
[ req ]
distinguished_name = dn
x509_extensions = v3
prompt = no
[ dn ]
CN = Portapapeles Local Signing
O = Portapapeles
C = ES
[ v3 ]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
subjectKeyIdentifier = hash
authorityKeyIdentifier = keyid
EOF

    if ! openssl req -x509 -newkey rsa:2048 -nodes -keyout "$tmpdir/key.pem" \
            -out "$tmpdir/cert.pem" -days 3650 -config "$tmpdir/config.cnf" >/dev/null 2>&1; then
        rm -rf "$tmpdir"
        return 1
    fi
    if ! openssl pkcs12 -export -inkey "$tmpdir/key.pem" -in "$tmpdir/cert.pem" \
            -out "$tmpdir/identity.p12" -name "$SIGN_IDENTITY" \
            -passout "pass:$password" >/dev/null 2>&1; then
        rm -rf "$tmpdir"
        return 1
    fi
    if ! security import "$tmpdir/identity.p12" -k "$SIGN_KEYCHAIN" \
            -P "$password" -T /usr/bin/codesign -T /usr/bin/security -A >/dev/null 2>&1; then
        rm -rf "$tmpdir"
        return 1
    fi
    security set-key-partition-list -S apple-tool:,apple:,codesign: -s \
        -k "$password" "$SIGN_KEYCHAIN" >/dev/null 2>&1 || true
    rm -rf "$tmpdir"
    return 0
}

echo "==> Compilando…"
mkdir -p "$BUILD_DIR"
clang \
  -fobjc-arc \
  -fmodules \
  -O1 \
  -Wno-deprecated-declarations \
  -mmacosx-version-min=13.0 \
  -arch x86_64 \
  -arch arm64 \
  -F "$PWD/Vendor" \
  -o "$BUILD_DIR/$APP_NAME" \
  SourcesObjC/*.m \
  -framework Cocoa \
  -framework Carbon \
  -framework ServiceManagement \
  -framework ApplicationServices \
  -framework Sparkle \
  -Wl,-rpath,@executable_path/../Frameworks

echo "==> Empaquetando…"
if [ -x Tools/makeicon.sh ] && [ -f Resources/AppIcon.png ]; then
  Tools/makeicon.sh >/dev/null
fi

rm -rf "$APP_DIR"
mkdir -p "$APP_DIR/Contents/MacOS" "$APP_DIR/Contents/Resources" "$APP_DIR/Contents/Frameworks"
cp "$BUILD_DIR/$APP_NAME" "$APP_DIR/Contents/MacOS/$APP_NAME"
cp Resources/Info.plist "$APP_DIR/Contents/Info.plist"

if [ -f Resources/AppIcon.icns ]; then
  cp Resources/AppIcon.icns "$APP_DIR/Contents/Resources/AppIcon.icns"
fi

if [ -d Vendor/Sparkle.framework ]; then
  ditto Vendor/Sparkle.framework "$APP_DIR/Contents/Frameworks/Sparkle.framework"
fi

echo "==> Firmando…"
if prepare_signing_identity \
   && codesign --force --deep --sign "$SIGN_IDENTITY" --identifier com.local.portapapeles "$APP_DIR" >/dev/null 2>&1; then
  echo "    Firma local estable: $SIGN_IDENTITY"
else
  echo "    ⚠️  No se pudo usar la firma local; se firma en modo ad-hoc."
  echo "    El permiso de Accesibilidad tendrá que concederse otra vez tras cada compilación."
  codesign --force --sign - --identifier com.local.portapapeles "$APP_DIR" >/dev/null
fi

codesign --verify --deep --strict "$APP_DIR" >/dev/null 2>&1 || true
xattr -dr com.apple.quarantine "$APP_DIR" 2>/dev/null || true

echo ""
echo "Listo: $APP_DIR"
echo "Puedes abrirlo con:  open \"$APP_DIR\""
echo "Para instalarlo, arrástralo a /Applications."
