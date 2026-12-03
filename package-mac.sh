
#!/bin/bash
set -euo pipefail

# Always run from the project directory.
ROOT_DIR="$(cd "$(dirname "$0")" && pwd)"
cd "$ROOT_DIR"

APP="dist/Croupier.app"
MACOS="$APP/Contents/MacOS"
FRAMEWORKS="$APP/Contents/Frameworks"
RESOURCES="$APP/Contents/Resources"

echo "Building Croupier.app..."

# Confirm the executable exists.
if [ ! -f "build/Croupier" ]; then
    echo "ERROR: build/Croupier not found. Compile the game first."
    exit 1
fi

# Get Homebrew package locations.
SFML="$(brew --prefix sfml@2)"
FREETYPE="$(brew --prefix freetype)"
VORBIS="$(brew --prefix libvorbis)"
OGG="$(brew --prefix libogg)"
FLAC="$(brew --prefix flac)"
PNG="$(brew --prefix libpng)"
BROTLI="$(brew --prefix brotli)"

# Recreate the app bundle.
rm -rf "$APP"
mkdir -p "$MACOS" "$FRAMEWORKS" "$RESOURCES"

# Copy the game executable.
cp "build/Croupier" "$MACOS/Croupier"

# Copy a dylib, following Homebrew symlinks.
copy_dylib() {
    if [ ! -e "$1" ]; then
        echo "ERROR: Missing library: $1"
        exit 1
    fi

    cp -L "$1" "$FRAMEWORKS/"
}

echo "Copying SFML..."
copy_dylib "$SFML/lib/libsfml-graphics.2.6.dylib"
copy_dylib "$SFML/lib/libsfml-window.2.6.dylib"
copy_dylib "$SFML/lib/libsfml-system.2.6.dylib"
copy_dylib "$SFML/lib/libsfml-audio.2.6.dylib"

echo "Copying SFML dependencies..."
copy_dylib "$FREETYPE/lib/libfreetype.6.dylib"
copy_dylib "$VORBIS/lib/libvorbisenc.2.dylib"
copy_dylib "$VORBIS/lib/libvorbisfile.3.dylib"
copy_dylib "$VORBIS/lib/libvorbis.0.dylib"
copy_dylib "$OGG/lib/libogg.0.dylib"
copy_dylib "$FLAC/lib/libFLAC.14.dylib"
copy_dylib "$PNG/lib/libpng16.16.dylib"
copy_dylib "$BROTLI/lib/libbrotlidec.1.dylib"
copy_dylib "$BROTLI/lib/libbrotlicommon.1.dylib"

# Copy game resources.
echo "Copying game assets..."
for folder in textures audio fonts shaders; do
    if [ ! -d "$folder" ]; then
        echo "ERROR: Missing asset directory: $folder"
        exit 1
    fi
    cp -R "$folder" "$RESOURCES/"
done

if [ ! -f "version.txt" ]; then
    echo "ERROR: version.txt not found."
    exit 1
fi

cp version.txt "$RESOURCES/"

# Copy macOS application icon.
if [ ! -f "build/Croupier.icns" ]; then
    echo "ERROR: build/Croupier.icns not found."
    exit 1
fi

cp "build/Croupier.icns" "$RESOURCES/Croupier.icns"

# Add a runtime search path to the executable.
EXECUTABLE="$MACOS/Croupier"
RPATH="@executable_path/../Frameworks"

if ! otool -l "$EXECUTABLE" | grep -Fq "$RPATH"; then
    install_name_tool -add_rpath "$RPATH" "$EXECUTABLE"
fi

# Rewrite Homebrew library references to bundled references.
echo "Fixing library references..."

for TARGET in "$EXECUTABLE" "$FRAMEWORKS"/*.dylib; do
    DEPENDENCIES=$(otool -L "$TARGET" | tail -n +2 | awk '{print $1}')

    while IFS= read -r DEPENDENCY; do
        case "$DEPENDENCY" in
            /opt/homebrew/*)
                LIBRARY_NAME="$(basename "$DEPENDENCY")"

                if [ -f "$FRAMEWORKS/$LIBRARY_NAME" ]; then
                    install_name_tool \
                        -change "$DEPENDENCY" \
                        "@rpath/$LIBRARY_NAME" \
                        "$TARGET"
                fi
                ;;
        esac
    done <<< "$DEPENDENCIES"
done

# Give bundled dylibs their own portable IDs.
for LIBRARY in "$FRAMEWORKS"/*.dylib; do
    LIBRARY_NAME="$(basename "$LIBRARY")"
    install_name_tool -id "@rpath/$LIBRARY_NAME" "$LIBRARY"
done

# Create the app's Info.plist.
cat > "$APP/Contents/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN"
"http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>Croupier</string>
    <key>CFBundleIdentifier</key>
    <string>com.croupier.game</string>
    <key>CFBundleName</key>
    <string>Croupier</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>CFBundleIconFile</key>
    <string>Croupier</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo ""
echo "=================================="
echo "Croupier.app packaged successfully!"
echo "Location: $APP"
echo "=================================="