# Fonctions communes (sourcé par « apps »).

die() { echo "apps : $*" >&2; exit 1; }

# Trouve le dossier d'une app : chemin, nom de dossier sous APPS_DIR, nom de l'app ou dossier courant.
resolve_app() {
    local arg="${1:-}" d
    if [ -z "$arg" ]; then
        [ -f ./app.env ] || die "précise l'app (dossier ou nom), ou lance depuis un dossier contenant app.env"
        pwd; return
    fi
    if [ -d "$arg" ] && [ -f "$arg/app.env" ]; then (cd "$arg" && pwd); return; fi
    if [ -f "$APPS_DIR/$arg/app.env" ]; then (cd "$APPS_DIR/$arg" && pwd); return; fi
    for d in "$APPS_DIR"/*/; do
        [ -f "$d/app.env" ] || continue
        if ( . "$d/app.env"; [ "${APP_NAME:-}" = "$arg" ] ); then (cd "$d" && pwd); return; fi
    done
    die "app introuvable : $arg"
}

# Charge la configuration de l'app et se place dans son dossier.
load_app() {
    APP_DIR="$1"
    cd "$APP_DIR"
    . "$KIT_DIR/defaults.env"
    [ -f "$KIT_DIR/defaults.local.env" ] && . "$KIT_DIR/defaults.local.env"
    unset PLATFORM DEVICES MAC_DESIGNED
    . ./app.env
    : "${APP_NAME:?app.env doit définir APP_NAME}" "${BUNDLE_ID:?app.env doit définir BUNDLE_ID}"
    LOCAL_CERT="${LOCAL_CERT:-$APP_NAME Local}"
    # defaults.env fournit le profil commun ; ce repli ne sert qu'à un kit dont defaults.env n'en définit pas.
    NOTARY_PROFILE="${NOTARY_PROFILE:-$(echo "$APP_NAME" | tr '[:upper:]' '[:lower:]')-notary}"
    ICON_SCRIPT="${ICON_SCRIPT:-design/make-icon.swift}"
    DOCS="${DOCS:-docs/INSTALLATION.md TUTO.md docs/APROPOS.md}"
    BUILD_DIR="build"
    PLATFORM="${PLATFORM:-macos}"
}

# Identité de signature : SIGN_IDENTITY si fournie, sinon le certificat local de l'app, sinon ad-hoc.
pick_identity() {
    [ -n "${SIGN_IDENTITY:-}" ] && return
    if security find-identity -p codesigning | grep -q "\"$LOCAL_CERT\""; then
        SIGN_IDENTITY="$LOCAL_CERT"
    else
        SIGN_IDENTITY="-"
        echo "Certificat « $LOCAL_CERT » absent : signature ad-hoc (les permissions macOS ne survivront pas aux builds)." >&2
        echo "→ apps cert  pour le créer." >&2
    fi
}

cmd_list() {
    local d found=0
    printf '%-22s %-14s %-9s %-10s %s\n' DOSSIER APP VERSION GIT DMG
    for d in "$APPS_DIR"/*/; do
        [ -f "$d/app.env" ] || continue
        found=1
        (
            . "$KIT_DIR/defaults.env"; PLATFORM=macos; . "$d/app.env"
            if [ "${PLATFORM:-macos}" = ios ]; then version="$(sed -n 's/.*MARKETING_VERSION: "\(.*\)"/\1/p' "$d/project.yml" 2>/dev/null | head -1)"; version="${version:-?}"
            else version="$(defaults read "$(cd "$d" && pwd)/Resources/Info" CFBundleShortVersionString 2>/dev/null || echo '?')"; fi
            dirty="$(git -C "$d" status --porcelain 2>/dev/null | grep -vc 'celtiore-vibe' || true)"
            [ -d "$d/.git" ] && git="$([ "$dirty" = 0 ] && echo propre || echo "$dirty modif.")" || git="sans git"
            dmg="$(ls "$d"/build/*.dmg 2>/dev/null | head -1 | xargs -I{} basename {} 2>/dev/null || true)"
            printf '%-22s %-14s %-9s %-10s %s\n' "$(basename "$d")" "$APP_NAME" "$version" "$git" "${dmg:--}"
        )
    done
    # Projets sans app.env (outils, scripts, recherches) : tout dossier avec un README.md ou un .git
    for d in "$APPS_DIR"/*/; do
        case "$(basename "$d")" in _*) continue ;; esac
        [ -f "$d/app.env" ] && continue
        [ -f "$d/README.md" ] || [ -d "$d/.git" ] || continue
        found=1
        dirty="$(git -C "$d" status --porcelain 2>/dev/null | wc -l | tr -d ' ')"
        [ -d "$d/.git" ] && git="$([ "$dirty" = 0 ] && echo propre || echo "$dirty modif.")" || git="sans git"
        printf '%-22s %-14s %-9s %-10s %s\n' "$(basename "$d")" "(outil)" "-" "$git" "-"
    done
    [ "$found" = 1 ] || echo "(aucune app)"
}
