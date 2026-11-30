#!/bin/bash
# Vérifications avant de pousser : tests, traductions, README, compilation Release (comme Recto).
#
#   ./Scripts/check.sh              → tout (environ deux minutes)
#   ./Scripts/check.sh --no-build   → sans la compilation Xcode
#
# Lancé automatiquement avant chaque push une fois le hook activé (une fois par clone) :
#   git config core.hooksPath .githooks
# Pour passer outre exceptionnellement : git push --no-verify
set -euo pipefail

cd "$(dirname "$0")/.."

BUILD=1
for arg in "$@"; do
    case "$arg" in
        --no-build) BUILD=0 ;;
        *) echo "Option inconnue : $arg" >&2; exit 2 ;;
    esac
done

step() { printf '\n==> %s\n' "$1"; }
fail() { printf '\n✗ %s\n' "$1" >&2; exit 1; }

step "Tests de la logique (swift test)"
if ! output="$(swift test 2>&1)"; then
    echo "$output" | grep -E "✘|error:|Expectation failed" | head -40
    fail "Des tests échouent."
fi
echo "$output" | grep -E "Test run with" | tail -1

step "Traductions (check-l10n.py)"
python3 Scripts/check-l10n.py || fail "Traductions incomplètes : python3 Scripts/check-l10n.py --fix-en"

step "README anglais et français (mêmes sections)"
headings() { grep -E '^#{1,4} ' "$1" | sed -E 's/^(#+).*/\1/'; }
if ! diff <(headings README.md) <(headings README.fr.md) >/dev/null; then
    fail "README.md et README.fr.md n'ont pas les mêmes sections."
fi
echo "Mêmes sections."

if [ "$BUILD" = 1 ]; then
    step "Compilation Release, Swift 6 strict (xcodebuild)"
    command -v xcodegen >/dev/null || fail "xcodegen manquant : brew install xcodegen"
    xcodegen generate --quiet
    # Dossier temporaire supprimé à la fin : aucune copie de Soon.app ne reste sur le disque.
    DERIVED="$(mktemp -d "${TMPDIR:-/tmp}/soon-check.XXXXXX")"
    LSREGISTER=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
    cleanup() {
        find "$DERIVED" -maxdepth 5 -name "*.app" -exec "$LSREGISTER" -u {} \; 2>/dev/null || true
        rm -rf "$DERIVED"
    }
    trap cleanup EXIT
    if ! output="$(xcodebuild -project Soon.xcodeproj -scheme Soon -configuration Release \
        -derivedDataPath "$DERIVED" CODE_SIGNING_ALLOWED=NO build 2>&1)"; then
        echo "$output" | grep -E "error:" | sort -u | head -40
        fail "La compilation échoue."
    fi
    warnings="$(echo "$output" | grep -E "^$(pwd)/(Sources|Packaging)/.*warning:" | sort -u || true)"
    if [ -n "$warnings" ]; then
        echo "$warnings"
        fail "La compilation produit des avertissements."
    fi
    echo "Compilation réussie, sans avertissement."
fi

printf '\n✓ Tout est en ordre.\n'
