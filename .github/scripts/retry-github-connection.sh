#!/usr/bin/env bash
set -uo pipefail

cleanup_path=
if [[ ${1:-} == --cleanup-path ]]; then
    cleanup_path=$2
    shift 2
fi

if (($# == 0)); then
    echo "Usage: $0 [--cleanup-path PATH] COMMAND [ARG ...]" >&2
    exit 2
fi

log_file="${RUNNER_TEMP:-${TMPDIR:-/tmp}}/github-retry-$$.log"
trap 'rm -f -- "$log_file"' EXIT
for attempt in 1 2 3; do
    "$@" 2>&1 | tee "$log_file"
    status=${PIPESTATUS[0]}
    if ((status == 0)); then
        exit 0
    fi

    if grep -Eqi 'github\.com|githubusercontent\.com' "$log_file" &&
        grep -Eqi 'Failed to connect|Connection (was )?reset|Connection refused|Connection timed out|Could not resolve (host|proxy)|Temporary failure in name resolution|Network is unreachable|TLS handshake timeout|Operation timed out|Unable to establish SSL connection' "$log_file"; then
        if [[ -n "$cleanup_path" ]]; then
            rm -rf -- "$cleanup_path"
        fi
        if ((attempt < 3)); then
            sleep $((attempt * 15))
            continue
        fi
    fi
    exit "$status"
done
