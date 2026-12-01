#!/usr/bin/env bash
# Build every yolk listed in images.json (or only the tags given as arguments)
# and run it the way Wings does: STARTUP with {{VAR}} placeholders plus the
# variables as environment. Fails on the first broken image.
#
#   scripts/test.sh                 # all images
#   scripts/test.sh java_21 debian  # selected tags
set -euo pipefail

cd "$(dirname "$0")/.."
IMAGE_PREFIX="${IMAGE_PREFIX:-ptero-yolks}"
SKIP_BUILD="${SKIP_BUILD:-0}"

green() { printf '\033[32m%s\033[0m\n' "$*"; }
red() { printf '\033[31m%s\033[0m\n' "$*"; }
bold() { printf '\033[1m%s\033[0m\n' "$*"; }

# images.json is one object per line, so plain sed is enough (no jq needed).
entries=$(grep -o '{[^}]*}' images.json)
field() { printf '%s' "$1" | sed -E "s/.*\"$2\": *\"([^\"]*)\".*/\1/"; }

# Runtime check per family: a command that must succeed inside the image.
runtime_check() {
    case "$1" in
        java) echo 'java -version 2>&1 | head -n1' ;;
        nodejs) echo 'node -e "console.log(\"node\", process.version)"' ;;
        python) echo 'python -c "import sys; print(\"python\", sys.version.split()[0])"' ;;
        bun) echo 'bun -e "console.log(\"bun\", Bun.version)"' ;;
        go) echo 'go version' ;;
        debian) echo 'cat /etc/os-release | grep PRETTY_NAME' ;;
    esac
}

passed=0
failed=0
selected=" $* "

while IFS= read -r entry; do
    family=$(field "$entry" family)
    arg=$(field "$entry" arg)
    version=$(field "$entry" version)
    tag=$(field "$entry" tag)
    if [ $# -gt 0 ] && [[ "$selected" != *" $tag "* ]]; then
        continue
    fi
    image="${IMAGE_PREFIX}:${tag}"
    bold "==> ${image} (${family}, ${arg}=${version})"

    if [ "$SKIP_BUILD" != "1" ]; then
        docker build --quiet -f "${family}/Dockerfile" --build-arg "${arg}=${version}" -t "$image" . >/dev/null
    fi

    check=$(runtime_check "$family")
    # The startup line mixes {{VAR}} placeholders, $(...) and an && chain,
    # exactly like real egg startup commands.
    # shellcheck disable=SC2016
    startup='echo "port={{SERVER_PORT}} memory={{SERVER_MEMORY}}M user=$(id -un) uid=$(id -u) cwd=$(pwd) pid1=$(cat /proc/1/comm)" && '"$check"
    output=$(docker run --rm \
        -e STARTUP="$startup" -e SERVER_PORT=25565 -e SERVER_MEMORY=1024 \
        "$image" 2>&1) || { red "container exited non-zero"; echo "$output"; failed=$((failed + 1)); continue; }

    ok=1
    for want in "port=25565" "memory=1024M" "user=container" "uid=988" "cwd=/home/container" "pid1=tini" "container@pterodactyl~"; do
        if [[ "$output" != *"$want"* ]]; then
            red "  missing: $want"
            ok=0
        fi
    done

    # STARTUP must be required: empty STARTUP exits with an error.
    if docker run --rm "$image" >/dev/null 2>&1; then
        red "  empty STARTUP should fail"
        ok=0
    fi

    # Placeholders that are not valid identifiers must be left untouched.
    weird=$(docker run --rm -e STARTUP='echo "{{not-a-var}}"' "$image" 2>&1 | tail -n1)
    if [ "$weird" != "{{not-a-var}}" ]; then
        red "  invalid placeholder was altered: $weird"
        ok=0
    fi

    # `docker stop` (SIGINT via STOPSIGNAL) must reach the server through tini
    # and let it shut down cleanly with exit code 0.
    name="yolk-test-$$"
    # shellcheck disable=SC2016
    docker run -d --name "$name" \
        -e STARTUP='trap "echo graceful-stop; exit 0" INT TERM; while true; do sleep 1; done' \
        "$image" >/dev/null
    sleep 1
    docker stop -t 10 "$name" >/dev/null
    stop_log=$(docker logs "$name" 2>&1 | tail -n1)
    stop_code=$(docker inspect "$name" --format '{{.State.ExitCode}}')
    docker rm "$name" >/dev/null
    if [ "$stop_log" != "graceful-stop" ] || [ "$stop_code" != "0" ]; then
        red "  graceful stop failed (log: $stop_log, exit: $stop_code)"
        ok=0
    else
        echo "  | docker stop -> graceful-stop (exit 0)"
    fi

    size=$(docker image inspect "$image" --format '{{.Size}}')
    printf '%s\n' "$output" | sed 's/^/  | /'
    if [ "$ok" = 1 ]; then
        green "  PASS ${tag} ($((size / 1024 / 1024)) MB)"
        passed=$((passed + 1))
    else
        failed=$((failed + 1))
    fi
done <<<"$entries"

echo
bold "Result: ${passed} passed, ${failed} failed"
[ "$failed" -eq 0 ]
