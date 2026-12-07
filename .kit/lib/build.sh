cmd_build() {
    if [ "$PLATFORM" = ios ]; then ios_build_all; return; fi
    echo "Compilation de ${APP_NAME}…"
    local bin
    if swift build -c release --arch arm64 --arch x86_64 2>/dev/null; then
        bin="$(swift build -c release --arch arm64 --arch x86_64 --show-bin-path)/$APP_NAME"
    else
        echo "Build universel indisponible, build pour l'architecture native." >&2
        swift build -c release
        bin="$(swift build -c release --show-bin-path)/$APP_NAME"
    fi

    local app="$BUILD_DIR/$APP_NAME.app"
    rm -rf "$app"
    mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
    cp "$bin" "$app/Contents/MacOS/$APP_NAME"
    cp Resources/Info.plist "$app/Contents/Info.plist"
    [ -f "Resources/$APP_NAME.icns" ] && cp "Resources/$APP_NAME.icns" "$app/Contents/Resources/$APP_NAME.icns"

    pick_identity
    # SIGN_FLAGS (ex. « --options runtime --timestamp ») est fourni par « dmg » pour la version distribuée.
    codesign --force --sign "$SIGN_IDENTITY" ${SIGN_FLAGS:-} --identifier "$BUNDLE_ID" "$app"
    echo "OK : $app (signé : $SIGN_IDENTITY)"
}
