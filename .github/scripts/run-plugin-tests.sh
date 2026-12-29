#!/bin/sh

# Runs inside a LRR container instance (via docker run) to test a
# given plugin artifact against its matching tests/ directory.
#
# The Ougi repo checkout is expected to be bind-mounted read-only at /mnt/ougi.
#
# Usage: run-plugin-tests.sh <plugin_path relative to /mnt/ougi> <tests_path relative to /mnt/ougi>
set -e

PM_PATH="$1"
TESTS_PATH="$2"

if [ -z "$PM_PATH" ] || [ -z "$TESTS_PATH" ]; then
    echo "usage: run-plugin-tests.sh <pm_path> <tests_path>" >&2
    exit 2
fi

OUGI_ROOT="${OUGI_ROOT:-/mnt/ougi}"
SRC_PM="${OUGI_ROOT}/${PM_PATH}"
SRC_TESTS="${OUGI_ROOT}/${TESTS_PATH}"
LRR_MOCKS="${OUGI_LRR_MOCKS:-${OUGI_ROOT}/.lanraragi/tests/mocks.pl}"

[ -f "$SRC_PM" ] || { echo "Plugin file not found: $SRC_PM" >&2; exit 2; }
[ -d "$SRC_TESTS" ] || { echo "Tests directory not found: $SRC_TESTS" >&2; exit 2; }
[ -f "$LRR_MOCKS" ] || { echo "LANraragi Redis mocks not found: $LRR_MOCKS" >&2; exit 2; }

# Extract the package name, e.g. "LANraragi::Plugin::Metadata::Ksk", and turn it
# into the lib-relative path LANraragi::Plugin::Metadata::Ksk -> LANraragi/Plugin/Metadata/Ksk.pm
PACKAGE=$(grep -m1 -E '^package[[:space:]]+[A-Za-z0-9_:]+;' "$SRC_PM" | sed -E 's/^package[[:space:]]+([A-Za-z0-9_:]+);.*/\1/')

if [ -z "$PACKAGE" ]; then
    echo "Could not find a 'package ...;' declaration in $SRC_PM" >&2
    exit 2
fi

REL_PM_PATH=$(echo "$PACKAGE" | sed 's#::#/#g').pm
DEST_PM="lib/${REL_PM_PATH}"

echo "Installing plugin under test as package ${PACKAGE} -> ${DEST_PM}"
mkdir -p "$(dirname "$DEST_PM")"
cp "$SRC_PM" "$DEST_PM"

echo "Copying tests from ${TESTS_PATH} -> tests/plugin-under-test"
rm -rf tests/plugin-under-test
mkdir -p tests/plugin-under-test
cp -r "$SRC_TESTS"/. tests/plugin-under-test/
cp "$LRR_MOCKS" tests/mocks.pl

echo "Running prove against tests/plugin-under-test"
prove -I /home/koyomi/perl5/lib/perl5 -r -l -v tests/plugin-under-test
