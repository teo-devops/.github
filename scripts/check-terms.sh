#!/usr/bin/env bash
# shellcheck disable=SC2001
# check-terms.sh: falla si un término de una lista PRIVADA aparece en el árbol,
# en ficheros sin trackear, en los mensajes/autores de commit o en el historial.
#
# La lista no vive en ningún repo. Fuentes, por orden:
#   1. TERMS (variable, una regex extendida por línea; en CI, desde un secret)
#   2. TERMS_FILE (por defecto ~/.config/teo-devops/employer-terms.txt)
# Sin lista: en CI falla (REQUIRE_TERMS=1), en local avisa y sale 0.
#
# Uso: check-terms.sh [--no-history]
set -euo pipefail
history=1
[[ "${1:-}" == "--no-history" ]] && history=0

list="$(mktemp)"; trap 'rm -f "$list"' EXIT
if [[ -n "${TERMS:-}" ]]; then
  printf '%s\n' "$TERMS" > "$list"
elif [[ -f "${TERMS_FILE:-$HOME/.config/teo-devops/employer-terms.txt}" ]]; then
  cp "${TERMS_FILE:-$HOME/.config/teo-devops/employer-terms.txt}" "$list"
elif [[ "${REQUIRE_TERMS:-0}" == "1" ]]; then
  echo "::error::check-terms: no hay lista (secret TERMS sin definir)"; exit 2
else
  echo "check-terms: sin lista, se omite (define TERMS o TERMS_FILE)"; exit 0
fi
sed -i -e 's/\r$//' -e '/^[[:space:]]*\(#.*\)\?$/d' "$list"
[[ -s "$list" ]] || { echo "check-terms: lista vacía"; exit 2; }

# Nunca imprimir la línea entera: podría reproducir el término en un log público.
# Solo fichero:línea.
status=0
if hits=$(git grep -I -n -i -E -f "$list" -- . 2>/dev/null | cut -d: -f1,2); [[ -n "$hits" ]]; then
  echo "check-terms: términos en ficheros versionados:"; sed 's/^/  /' <<<"$hits"; status=1
fi
mapfile -t untracked < <(git ls-files --others --exclude-standard)
if (( ${#untracked[@]} )); then
  if hits=$(grep -I -n -i -E -f "$list" -- "${untracked[@]}" 2>/dev/null | cut -d: -f1,2); [[ -n "$hits" ]]; then
    echo "check-terms: términos en ficheros sin versionar:"; sed 's/^/  /' <<<"$hits"; status=1
  fi
fi
if (( history )) && git rev-parse -q --verify HEAD >/dev/null; then
  if git log --all --format='%an%n%ae%n%cn%n%ce%n%B' | grep -q -i -E -f "$list"; then
    echo "check-terms: términos en autores o mensajes de commit:"
    git log --all --format='%h %an %ae %cn %ce%n%B%x00' | tr '\n' ' ' | tr '\0' '\n' | grep -i -E -f "$list" | cut -c1-8 | sed 's/^/  commit /'
    status=1
  fi
  if git log -p --all --no-color | grep -q -i -E -f "$list"; then
    echo "check-terms: términos en el historial (diffs):"
    git log --all --format=%h -G"$(paste -sd'|' "$list")" -i | sed 's/^/  commit /' | head -20
    status=1
  fi
fi
(( status == 0 )) && echo "check-terms: OK"
exit $status
