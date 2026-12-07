# Certificat de signature local : garde la même identité d'un build à l'autre, donc les permissions macOS tiennent.
cmd_cert() {
    if [ "$PLATFORM" = ios ]; then echo "App iOS : signature automatique (équipe $TEAM_ID), pas de certificat local."; return; fi
    if security find-identity -p codesigning | grep -q "\"$LOCAL_CERT\""; then
        echo "Certificat « $LOCAL_CERT » déjà présent."
        return
    fi
    local work pass; work="$(mktemp -d)"
    trap 'rm -rf "$work"' RETURN
    pass="$(openssl rand -hex 16)"
    cat > "$work/openssl.cnf" <<CNF
[req]
distinguished_name = dn
x509_extensions = ext
prompt = no
[dn]
CN = $LOCAL_CERT
[ext]
basicConstraints = critical,CA:false
keyUsage = critical,digitalSignature
extendedKeyUsage = critical,codeSigning
CNF
    openssl req -x509 -newkey rsa:2048 -nodes -keyout "$work/key.pem" -out "$work/cert.pem" -days 3650 -config "$work/openssl.cnf" 2>/dev/null
    # Algorithmes anciens : le `security import` de macOS ne lit pas le PKCS12 par défaut d'OpenSSL 3.
    openssl pkcs12 -export -inkey "$work/key.pem" -in "$work/cert.pem" -out "$work/cert.p12" -passout "pass:$pass" \
        -keypbe PBE-SHA1-3DES -certpbe PBE-SHA1-3DES -macalg sha1 2>/dev/null
    security import "$work/cert.p12" -k ~/Library/Keychains/login.keychain-db -P "$pass" -T /usr/bin/codesign >/dev/null
    security find-identity -p codesigning | grep -q "\"$LOCAL_CERT\"" || die "import du certificat « $LOCAL_CERT » échoué"
    echo "OK : certificat « $LOCAL_CERT » créé dans le trousseau de session."
}
