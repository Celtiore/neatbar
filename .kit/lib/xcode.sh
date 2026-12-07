# apps xcode [app] [--workspace] [--check]
#   génère <Nom>.xcodeproj depuis project.yml (XcodeGen) : cible app + cible de tests, schéma partagé « <Nom> »
#   (Run, Test, Profile, Archive). Le projet est commité : il s'ouvre tel quel dans Xcode.
#   --workspace  crée aussi <Nom>.xcworkspace (projet + paquets locaux `Packages/*` + sous-projets `*/*.xcodeproj`) ;
#                sans l'option, il n'est créé que s'il y a de tels éléments en plus de l'app.
#   --check      compile et teste le projet avec xcodebuild (sans signature), dans build/xcode-derived ; le produit
#                (build/xcode-derived/Build/Products) est retiré ensuite, sinon Spotlight montre l'app en double.
cmd_xcode() {
    command -v xcodegen >/dev/null || die "xcodegen introuvable (brew install xcodegen)"
    xcodegen generate --quiet
    [ -d "$APP_NAME.xcodeproj" ] || die "xcodegen n'a pas produit $APP_NAME.xcodeproj"
    xcode_workspace
    if [ "${XCODE_CHECK:-0}" = 1 ]; then xcode_check; fi
    echo "Xcode : open $(xcode_entry)"
}

# Ce qui s'ouvre dans Xcode : le workspace s'il existe, sinon le projet.
xcode_entry() {
    if [ -d "$APP_NAME.xcworkspace" ]; then echo "$APP_NAME.xcworkspace"; else echo "$APP_NAME.xcodeproj"; fi
}

xcode_workspace() {
    local extras=() e
    for e in Packages/*/Package.swift; do [ -f "$e" ] && extras+=("group:$(dirname "$e")"); done
    for e in */*.xcodeproj; do [ -d "$e" ] && extras+=("group:$e"); done
    if [ "${XCODE_WORKSPACE:-0}" != 1 ] && [ ${#extras[@]} -eq 0 ]; then return 0; fi
    mkdir -p "$APP_NAME.xcworkspace"
    {
        echo '<?xml version="1.0" encoding="UTF-8"?>'
        echo '<Workspace version = "1.0">'
        echo "   <FileRef location = \"group:$APP_NAME.xcodeproj\"></FileRef>"
        for e in ${extras[@]+"${extras[@]}"}; do echo "   <FileRef location = \"$e\"></FileRef>"; done
        echo '</Workspace>'
    } > "$APP_NAME.xcworkspace/contents.xcworkspacedata"
    echo "Workspace : $APP_NAME.xcworkspace (${#extras[@]} élément(s) en plus du projet)"
}

xcode_check() {
    if [ "$PLATFORM" = ios ]; then ios_build_all && ios_test; return; fi
    local target=(-project "$APP_NAME.xcodeproj")
    [ -d "$APP_NAME.xcworkspace" ] && target=(-workspace "$APP_NAME.xcworkspace")
    echo "Contrôle Xcode (build + tests, sans signature)…"
    xcodebuild "${target[@]}" -scheme "$APP_NAME" -configuration Debug -destination 'platform=macOS' \
        -derivedDataPath build/xcode-derived CODE_SIGNING_ALLOWED=NO -quiet test \
        || die "xcodebuild a échoué : ouvrir $(xcode_entry) dans Xcode pour lire l'erreur"
    # Le produit du contrôle n'a pas d'usage : laissé là, Spotlight l'affiche à côté de l'app de `apps build`.
    # Les intermédiaires restent, le prochain contrôle est incrémental.
    rm -rf build/xcode-derived/Build/Products
}
