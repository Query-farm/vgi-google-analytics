#!/usr/bin/env bash
# Assert the release tag matches the package version (vgi_google_analytics/__init__.py), so a `vX.Y.Z` tag can
# never publish an image built from a mismatched version. Called with the tag as $1
# (e.g. "v0.1.0"). Dependency-free.
set -euo pipefail

tag="${1:?usage: check-version.sh <tag>}"
want="${tag#v}"  # strip a leading 'v'
have="$(grep -m1 '^__version__' vgi_google_analytics/__init__.py | sed -E 's/.*"([^"]+)".*/\1/')"

if [ "$want" != "$have" ]; then
  echo "Version mismatch: tag ${tag} (-> ${want}) != vgi_google_analytics/__init__.py version ${have}" >&2
  exit 1
fi
echo "Version OK: vgi_google_analytics/__init__.py ${have} matches tag ${tag}"
