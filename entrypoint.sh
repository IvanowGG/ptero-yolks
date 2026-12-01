#!/bin/bash
# ptero-yolks entrypoint: runs the server startup command the same way the
# official Pterodactyl yolks do. Wings passes the egg's startup line in
# $STARTUP with {{VARIABLE}} placeholders; we turn them into ${VARIABLE}
# shell expansions and evaluate the result inside /home/container.

cd /home/container || exit 1

# Make the internal Docker IP address available to processes.
INTERNAL_IP=$(ip route get 1 2>/dev/null | awk '{for (i = 1; i < NF; i++) if ($i == "src") { print $(i + 1); exit }}')
export INTERNAL_IP

# Timezone default (Wings sets TZ, standalone runs may not).
export TZ="${TZ:-UTC}"

# Print the runtime version so it shows up in the panel console.
if [ -n "${YOLK_VERSION_CMD:-}" ]; then
    eval "${YOLK_VERSION_CMD}" 2>&1 | head -n 3
fi

if [ -z "${STARTUP:-}" ]; then
    echo "ptero-yolks: STARTUP is empty, nothing to run." >&2
    echo "Set the STARTUP environment variable, e.g. STARTUP='java -jar {{SERVER_JARFILE}}'" >&2
    exit 1
fi

# Replace {{VAR}} placeholders with ${VAR} (only valid shell identifiers).
MODIFIED_STARTUP=$(printf '%s' "${STARTUP}" | sed -E 's/\{\{([A-Za-z_][A-Za-z0-9_]*)\}\}/${\1}/g')
# Show the expanded command the way the panel console does.
DISPLAY_STARTUP="${STARTUP}"
for name in $(printf '%s' "${STARTUP}" | grep -oE '\{\{[A-Za-z_][A-Za-z0-9_]*\}\}' | tr -d '{}' | sort -u); do
    DISPLAY_STARTUP="${DISPLAY_STARTUP//"{{${name}}}"/${!name}}"
done
printf '\033[1m\033[33mcontainer@pterodactyl~ \033[0m%s\n' "${DISPLAY_STARTUP}"

# Run the server. tini (PID 1) forwards signals to this process group.
eval "${MODIFIED_STARTUP}"
