#!/usr/bin/env bash
# Detects the plugin changed by a PR and, when tests/<plugin-key>/ exists,
# emits it as a single-entry GitHub Actions matrix.
#
# Usage: detect-plugin-tests.sh <base_sha> <head_sha>
set -euo pipefail

BASE_SHA="${1:?usage: detect-plugin-tests.sh <base_sha> <head_sha>}"
HEAD_SHA="${2:?usage: detect-plugin-tests.sh <base_sha> <head_sha>}"

plugin_paths="$(
    git diff --name-only --diff-filter=ACMR "${BASE_SHA}" "${HEAD_SHA}" -- artifacts |
        grep -E '^artifacts/[^/]+/[^/]+/[^/]+\.pm$' || true
)"

if [ -z "${plugin_paths}" ]; then
    echo "[]"
    exit 0
fi

mapfile -t plugins <<< "${plugin_paths}"
if [ "${#plugins[@]}" -ne 1 ]; then
    echo "Expected exactly one changed plugin, found ${#plugins[@]}." >&2
    exit 1
fi

plugin_path="${plugins[0]}"
plugin_key="${plugin_path#artifacts/}"
plugin_key="${plugin_key%%/*}"
tests_path="tests/${plugin_key}"

shopt -s nullglob
test_files=("${tests_path}"/*.t)
if [ "${#test_files[@]}" -eq 0 ]; then
    echo "[]"
    exit 0
fi

jq -nc \
    --arg namespace "${plugin_key}" \
    --arg pm_path "${plugin_path}" \
    --arg tests_path "${tests_path}" \
    '[{namespace: $namespace, pm_path: $pm_path, tests_path: $tests_path}]'
