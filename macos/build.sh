#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
exec bash tools/share.sh --app-only "$@"
