#!/usr/bin/env bash
# Signs an app with our Developer ID, has Apple notarize it and staples the ticket: sign.sh <NaNotes.app>.
# Run it under `nako secret run` for each of the three keys below.
set -euo pipefail
umask 077
: "${NAKO_MACOS_DEVELOPER_ID_CERT:?}" "${NAKO_MACOS_DEVELOPER_ID_KEY:?}" "${NAKO_MACOS_NOTARY_API_KEY:?}"
keys=$(mktemp -d); trap 'rm -rf "$keys"' EXIT
printf '%s\n' "$NAKO_MACOS_DEVELOPER_ID_KEY" >"$keys/key.pem"
printf '%s\n' "$NAKO_MACOS_DEVELOPER_ID_CERT" >"$keys/cert.pem"
printf '%s\n' "$NAKO_MACOS_NOTARY_API_KEY" >"$keys/api.json"
rcodesign sign --pem-file "$keys/key.pem" --pem-file "$keys/cert.pem" --code-signature-flags runtime "$1"
rcodesign notary-submit --api-key-file "$keys/api.json" --max-wait-seconds 1200 --staple "$1"
