cmd_icon() {
    if [ "$PLATFORM" = ios ]; then ios_icon; return; fi
    [ -f "$ICON_SCRIPT" ] || die "script d'icône introuvable : $ICON_SCRIPT"
    local work; work="$(mktemp -d)"
    trap 'rm -rf "$work"' RETURN
    swiftc -o "$work/make-icon" "$ICON_SCRIPT"
    "$work/make-icon" "$work/icon-1024.png"
    local set="$work/$APP_NAME.iconset" size double
    mkdir "$set"
    for size in 16 32 128 256 512; do
        double=$((size * 2))
        sips -z "$size" "$size" "$work/icon-1024.png" --out "$set/icon_${size}x${size}.png" >/dev/null
        sips -z "$double" "$double" "$work/icon-1024.png" --out "$set/icon_${size}x${size}@2x.png" >/dev/null
    done
    mkdir -p Resources
    iconutil -c icns "$set" -o "Resources/$APP_NAME.icns"
    echo "OK : Resources/$APP_NAME.icns"
}
