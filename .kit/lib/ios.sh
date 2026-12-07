# Cibles iOS / iPadOS (et « iPad conçu pour Mac ») : build et tests par xcodebuild, sans signature (simulateur).
# La signature réelle (appareil, TestFlight) est automatique, équipe TEAM_ID : voir le skill celtiore-vibe:testflight.

# Premier simulateur disponible d'une famille ($1 = iphone | ipad), ou celui imposé par IOS_SIM / IPAD_SIM.
ios_sim() {
    local family="$1" forced name
    if [ "$family" = ipad ]; then forced="${IPAD_SIM:-}"; else forced="${IOS_SIM:-}"; fi
    if [ -n "$forced" ]; then echo "$forced"; return; fi
    if [ "$family" = ipad ]; then name="iPad"; else name="iPhone"; fi
    name="$(xcrun simctl list devices available | sed -E 's/^ +//; s/ \([0-9A-F-]{36}\).*//' | grep -E "^$name " | head -1)"
    [ -n "$name" ] || die "aucun simulateur $name disponible (xcrun simctl list devices available)"
    echo "$name"
}

ios_xcodebuild() {  # $1 = action, $2 = destination, reste = options
    local action="$1" dest="$2"; shift 2
    local target=(-project "$APP_NAME.xcodeproj")
    [ -d "$APP_NAME.xcworkspace" ] && target=(-workspace "$APP_NAME.xcworkspace")
    xcodebuild "${target[@]}" -scheme "$APP_NAME" -configuration Debug -destination "$dest" \
        -derivedDataPath build/xcode-derived CODE_SIGNING_ALLOWED=NO "$@" -quiet "$action"
}

ios_build_all() {
    local family sim
    [ -d "$APP_NAME.xcodeproj" ] || cmd_xcode
    for family in ${DEVICES:-iphone}; do
        sim="$(ios_sim "$family")"
        echo "Compilation de $APP_NAME pour ${sim}…"
        ios_xcodebuild build "platform=iOS Simulator,name=$sim" || die "build ${sim} en échec"
    done
    if [ "${MAC_DESIGNED:-0}" = 1 ]; then
        if [ "$(uname -m)" = arm64 ]; then
            echo "Compilation de $APP_NAME pour Mac (iPad conçu pour Mac)…"
            ios_xcodebuild build 'platform=macOS,variant=Designed for iPad' || die "build « Designed for iPad » en échec"
        else
            echo "Mac Intel : variante « iPad conçu pour Mac » non contrôlée." >&2
        fi
    fi
    echo "OK : $APP_NAME compilée (build/xcode-derived)"
}

ios_test() {
    local family sim
    family="${DEVICES%% *}"; family="${family:-iphone}"
    sim="$(ios_sim "$family")"
    echo "Tests de $APP_NAME sur ${sim}…"
    ios_xcodebuild test "platform=iOS Simulator,name=$sim" || die "tests en échec sur ${sim}"
}

# Icône : PNG 1024 sans transparence dans le catalogue d'actifs.
ios_icon() {
    [ -f "$ICON_SCRIPT" ] || die "script d'icône introuvable : $ICON_SCRIPT"
    local work; work="$(mktemp -d)"
    swiftc -o "$work/make-icon" "$ICON_SCRIPT"
    mkdir -p Resources/Assets.xcassets/AppIcon.appiconset
    "$work/make-icon" Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png
    rm -rf "$work"
    echo "OK : Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png"
}
