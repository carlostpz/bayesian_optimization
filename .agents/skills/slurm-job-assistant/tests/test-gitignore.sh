#!/usr/bin/env bash
#
# test-gitignore.sh — verifica que o .gitignore de job preserva evidencia.
# Cria repositorio Git temporario; nao toca no repositorio real.

set -Eeuo pipefail

ROOT=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
TMP=$(mktemp -d)
trap 'rm -rf "$TMP"' EXIT

PASS=0
FAIL=0

ok()  { PASS=$((PASS+1)); printf '[PASS] %s\n' "$*"; }
bad() { FAIL=$((FAIL+1)); printf '[FAIL] %s\n' "$*"; }

cp "$ROOT/templates/.gitignore" "$TMP/.gitignore"
git -C "$TMP" init -q

mkdir -p "$TMP/logs/evidencias" "$TMP/results" "$TMP/build" "$TMP/__pycache__" "$TMP/scratch"
: > "$TMP/logs/run.out"
: > "$TMP/logs/run.err"
: > "$TMP/logs/metadata-1.txt"
: > "$TMP/logs/evidencias/run-final.out"
: > "$TMP/results/resultado.csv"
: > "$TMP/results/resultado.json"
: > "$TMP/build/objeto.o"
: > "$TMP/__pycache__/mod.pyc"
: > "$TMP/scratch/dados.bin"
: > "$TMP/core"

expect_ignored() {
    if git -C "$TMP" check-ignore -q "$1"; then ok "ignorado: $1"; else bad "deveria ser ignorado: $1"; fi
}

expect_tracked() {
    if git -C "$TMP" check-ignore -q "$1"; then bad "deveria ser rastreado: $1"; else ok "rastreado: $1"; fi
}

expect_ignored "logs/run.out"
expect_ignored "logs/run.err"
expect_ignored "logs/metadata-1.txt"
expect_ignored "build/objeto.o"
expect_ignored "__pycache__/mod.pyc"
expect_ignored "core"

expect_tracked "logs/evidencias/run-final.out"
expect_tracked "results/resultado.csv"
expect_tracked "results/resultado.json"
expect_tracked "scratch/dados.bin"

git -C "$TMP" add -A
if git -C "$TMP" ls-files --error-unmatch ".gitignore" >/dev/null 2>&1; then
    ok "o proprio .gitignore e rastreado"
else
    bad ".gitignore nao foi rastreado"
fi

count=$(git -C "$TMP" ls-files | wc -l | tr -d ' ')
if [ "$count" -eq 5 ]; then
    ok "5 arquivos rastreados (gitignore + 4 evidencias)"
else
    bad "esperado 5 arquivos rastreados, encontrado $count"
    git -C "$TMP" ls-files
fi

printf '\n== test-gitignore: %d passed, %d failed ==\n' "$PASS" "$FAIL"
[ "$FAIL" -eq 0 ]
