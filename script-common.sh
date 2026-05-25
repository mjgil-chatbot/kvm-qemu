#!/usr/bin/env bash

resolve_host_rust_chatbot() {
    local script_dir="${1:?script directory is required}"

    if [ -n "${HOST_RUST_CHATBOT:-}" ]; then
        printf '%s\n' "$HOST_RUST_CHATBOT"
        return 0
    fi

    local candidate="$script_dir/../rust-chatbot"
    if [ -d "$candidate" ]; then
        (
            cd "$candidate" || return 1
            pwd
        )
        return 0
    fi

    return 1
}
