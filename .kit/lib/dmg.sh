# DMG signé Developer ID et notarisé : app, raccourci Applications, mode d'emploi (HTML) et licence.
# Prérequis : un profil notarytool au trousseau, commun à toutes les apps (`NOTARY_PROFILE` de defaults.env). Création, une fois, par
# l'utilisateur, avec la clé App Store Connect et sans mot de passe dans la conversation :
#   xcrun notarytool store-credentials "<profil>" --key <clé App Store Connect> --key-id <KeyID> --issuer <IssuerUUID>
# Variante : --apple-id <adresse-complète> --team-id <TEAM_ID> (mot de passe d'app saisi en masqué).
# Attention : `apps dmg` re-signe l'app en Developer ID ; refaire `apps build` ensuite pour retrouver le certificat local.
cmd_dmg() {
    [ "$PLATFORM" = ios ] && die "pas de DMG pour une app iOS : build appareil puis TestFlight (skill celtiore-vibe:testflight)"
    local notarize=1
    [ "${SKIP_NOTARIZE:-0}" = 1 ] && notarize=0
    if [ "$notarize" = 1 ] && ! xcrun notarytool history --keychain-profile "$NOTARY_PROFILE" >/dev/null 2>&1; then
        echo "Profil de notarisation « $NOTARY_PROFILE » introuvable dans le trousseau." >&2
        echo "Crée-le une fois (geste à ta charge, les secrets ne passent jamais par la conversation) :" >&2
        echo "  xcrun notarytool store-credentials \"$NOTARY_PROFILE\" --key <clé App Store Connect> --key-id <KeyID> --issuer <IssuerUUID>" >&2
        echo "(ou --no-notarize pour un test local sans notarisation)" >&2
        exit 1
    fi
    command -v pandoc >/dev/null || die "pandoc introuvable (brew install pandoc)"

    ( export SIGN_IDENTITY="$DEV_ID" SIGN_FLAGS="--options runtime --timestamp"; cmd_build )
    local app="$BUILD_DIR/$APP_NAME.app"
    codesign --verify --deep --strict "$app"

    if [ "$notarize" = 1 ]; then
        local zipdir; zipdir="$(mktemp -d)"
        ditto -c -k --keepParent "$app" "$zipdir/$APP_NAME.zip"
        xcrun notarytool submit "$zipdir/$APP_NAME.zip" --keychain-profile "$NOTARY_PROFILE" --wait
        rm -rf "$zipdir"
        xcrun stapler staple "$app"
    fi

    local version dmg stage css doc
    version="$(defaults read "$PWD/$app/Contents/Info" CFBundleShortVersionString)"
    dmg="$BUILD_DIR/$APP_NAME-$version.dmg"
    stage="$(mktemp -d)"
    trap 'rm -rf "$stage"' RETURN
    cp -R "$app" "$stage/"
    ln -s /Applications "$stage/Applications"
    cp LICENSE "$stage/Licence.txt"
    : > "$stage/.mode-emploi.md"
    for doc in $DOCS; do { cat "$doc"; printf '\n\n'; } >> "$stage/.mode-emploi.md"; done
    { printf '```\n'; cat LICENSE; printf '```\n'; } >> "$stage/.mode-emploi.md"
    css="docs/style.css"; [ -f "$css" ] || css="$KIT_DIR/assets/style.css"
    pandoc "$stage/.mode-emploi.md" --standalone --embed-resources --toc --toc-depth=1 \
        --metadata title="$APP_NAME $version — mode d'emploi" --metadata lang=fr \
        --css "$css" -o "$stage/Mode d'emploi.html"
    rm "$stage/.mode-emploi.md"

    rm -f "$dmg"
    hdiutil create -volname "$APP_NAME $version" -srcfolder "$stage" -fs HFS+ -format UDZO -ov "$dmg" >/dev/null
    codesign --force --sign "$DEV_ID" --timestamp "$dmg"

    if [ "$notarize" = 1 ]; then
        xcrun notarytool submit "$dmg" --keychain-profile "$NOTARY_PROFILE" --wait
        xcrun stapler staple "$dmg"
        spctl --assess --type open --context context:primary-signature -vv "$dmg"
    fi
    hdiutil verify "$dmg" >/dev/null
    echo "OK : $dmg ($(du -h "$dmg" | cut -f1))$([ "$notarize" = 1 ] && echo ", notarisé" || echo ", NON notarisé")"
}
