#!/usr/bin/env bash
# Stands in for Apple's codesign on Linux, where Blood asks for it: ad hoc signs the last argument.
set -euo pipefail
exec rcodesign sign "${@: -1}"
