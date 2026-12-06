#!/usr/bin/env bash
# Usage: bin/test-matrix.sh [-p "8.3 8.4"] [-l "12 13"] [-k]   (-k keeps the work dirs)
set -uo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ENGINE="${CONTAINER_ENGINE:-docker}"
PHPS="8.1 8.2 8.3 8.4 8.5 8.6"
LARAVELS="10 11 12 13"
KEEP=0

while getopts "p:l:k" opt; do
  case $opt in
    p) PHPS="$OPTARG" ;;
    l) LARAVELS="$OPTARG" ;;
    k) KEEP=1 ;;
    *) exit 2 ;;
  esac
done

declare -A TESTBENCH=([10]="^8.0" [11]="^9.0" [12]="^10.0" [13]="^11.0")

excluded() {
  case "$1/$2" in
    8.1/11|8.1/12|8.1/13|8.2/13) return 0 ;;
  esac
  return 1
}

image_for() {
  local tag="laravel-debounce-matrix-v3:php$1"
  if ! "$ENGINE" image inspect "$tag" >/dev/null 2>&1; then
    printf 'FROM php:%s-cli\nRUN apt-get update && apt-get install -y --no-install-recommends git unzip && rm -rf /var/lib/apt/lists/*\nCOPY --from=mlocati/php-extension-installer /usr/bin/install-php-extensions /usr/bin/\nRUN install-php-extensions intl mbstring\nCOPY --from=composer:2 /usr/bin/composer /usr/bin/composer\n' "$1" \
      | "$ENGINE" build -q -t "$tag" - >/dev/null || return 1
  fi
  echo "$tag"
}

WORK="$(mktemp -d "${TMPDIR:-/tmp}/debounce-matrix.XXXXXX")"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/laravel-debounce-matrix/composer"
mkdir -p "$CACHE"
declare -a RESULTS=()

for php in $PHPS; do
  for lv in $LARAVELS; do
    excluded "$php" "$lv" && continue
    name="php$php-laravel$lv"
    dir="$WORK/$name"
    log="$WORK/$name.log"
    mkdir -p "$dir"
    (cd "$ROOT" && git ls-files -co --exclude-standard | grep -v -e '^vendor/' -e '^composer.lock$' | tar -cf - -T -) | tar -xf - -C "$dir"

    printf '%-22s ' "$name"
    if ! img="$(image_for "$php")"; then
      echo "IMAGE BUILD FAILED"; RESULTS+=("$name|IMAGE-FAIL|"); continue
    fi

    "$ENGINE" run --rm -u "$(id -u):$(id -g)" \
      -e HOME=/tmp -e COMPOSER_HOME=/tmp/composer -e COMPOSER_CACHE_DIR=/cache \
      -v "$dir:/app" -v "$CACHE:/cache" -w /app "$img" bash -c "
        composer config policy.advisories.block false &&
        composer require 'laravel/framework:$lv.*' 'orchestra/testbench:${TESTBENCH[$lv]}' --no-interaction --no-update -q &&
        composer update --prefer-dist --no-interaction --no-progress &&
        composer show laravel/framework | grep '^versions' &&
        composer test
      " >"$log" 2>&1
    code=$?

    version="$(grep -m1 '^versions' "$log" | awk '{print $NF}')"
    summary="$(sed 's/\x1b\[[0-9;]*m//g' "$log" | grep -aE '^(OK \(|Tests: )' | tail -1)"
    if [ $code -eq 0 ]; then status=PASS; else status=FAIL; fi
    echo "$status  ${version:-?}  ${summary:-see log}"
    RESULTS+=("$name|$status|$log")
  done
done

echo
echo "Logs: $WORK"
failed=0
for r in "${RESULTS[@]}"; do
  IFS='|' read -r n s l <<<"$r"
  [ "$s" != PASS ] && failed=1 && echo "  $s  $n  $l"
done

if [ $KEEP -eq 0 ] && [ $failed -eq 0 ]; then
  rm -rf "$WORK"
fi
exit $failed
