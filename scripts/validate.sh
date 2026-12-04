#!/usr/bin/env bash
# Graceful entry point for the repo validator.
#
# The real checks live in scripts/validate.py. Python can't recover from "Python is
# not installed" (the interpreter is what's missing), so this wrapper handles that case:
#   - Python 3.11+ found -> run the full validator and propagate its exit code
#                           (real validation failures still fail, as intended).
#   - none found         -> print a WARNING and exit 0, so a missing interpreter never
#                          blocks a contributor. Deep validation still runs in CI, which
#                          pins Python (see .github/workflows/validate.yml), and
#                          `claude plugin validate .` covers the basics without Python.
set -u

here="$(cd "$(dirname "$0")" && pwd)"

# The scripts target Python 3.11+. Take the first interpreter on PATH that is new enough,
# so a stock macOS python3 (3.9) is passed over for a newer one when both are installed.
py=""
for cand in python3 python3.15 python3.14 python3.13 python3.12 python3.11 python; do
  if command -v "$cand" >/dev/null 2>&1 \
      && "$cand" -c 'import sys; sys.exit(0 if sys.version_info >= (3, 11) else 1)' 2>/dev/null; then
    py="$cand"
    break
  fi
done

if [ -z "$py" ]; then
  echo "WARNING: Python 3.11+ not found — skipping deep manifest/frontmatter validation." >&2
  echo "         This is optional locally. For full checks install Python 3.11 or newer" >&2
  echo "         (or run 'uv run --python 3.11 python scripts/validate.py'), or run" >&2
  echo "         'claude plugin validate .' (no Python required)." >&2
  exit 0
fi

exec "$py" "$here/validate.py" "$@"
