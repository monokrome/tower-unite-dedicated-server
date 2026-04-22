#!/usr/bin/env bash
set -euo pipefail

: "${TU_HOME:=/home/steam/towerunite}"
: "${STEAMCMD_DIR:=/home/steam/steamcmd}"

: "${SERVER_TITLE:=Tower Unite Dedicated Condo}"
: "${MAX_PLAYERS:=32}"
: "${PORT:=7777}"
: "${QUERY_PORT:=27016}"
: "${CONDO_MAP:=/Game/Maps/C_Condo}"
: "${CONDO_AUTO_SAVE:=True}"
: "${CONDO_BACKUPS_ENABLED:=True}"
: "${CONDO_FILE:=}"
: "${ADMIN_STEAM_IDS:=}"
: "${MULTIHOME:=}"
: "${VALIDATE:=true}"
: "${SKIP_UPDATE:=false}"

require() {
    local name=$1
    if [[ -z "${!name:-}" ]]; then
        echo "fatal: ${name} is required" >&2
        exit 64
    fi
}

require STEAM_LOGIN_TOKEN
require TOWER_LOGIN_TOKEN

TU_APP_ID=439660
CONFIG_DIR="${TU_HOME}/Tower/Saved/Config/LinuxServer"
BIN_DIR="${TU_HOME}/Tower/Binaries/Linux"
SERVER_BIN="${BIN_DIR}/TowerServer-Linux-Shipping"

install_or_update() {
    if [[ "${SKIP_UPDATE}" == "true" && -x "${SERVER_BIN}" ]]; then
        echo "skip-update: using existing install"
        return
    fi
    local validate_arg=""
    [[ "${VALIDATE}" == "true" ]] && validate_arg="validate"
    echo "steamcmd: installing/updating app ${TU_APP_ID} into ${TU_HOME}"
    "${STEAMCMD_DIR}/steamcmd.sh" \
        +force_install_dir "${TU_HOME}" \
        +login anonymous \
        +app_update "${TU_APP_ID}" ${validate_arg} \
        +quit
}

link_steamclient() {
    local src="${TU_HOME}/linux64/steamclient.so"
    if [[ ! -f "${src}" ]]; then
        echo "warn: ${src} not found — server may fail to start" >&2
        return
    fi
    mkdir -p "${BIN_DIR}"
    cp -f "${src}" "${BIN_DIR}/steamclient.so"
}

render_config() {
    mkdir -p "${CONFIG_DIR}"
    local cfg="${CONFIG_DIR}/TowerServer.ini"
    {
        echo "[/Script/TowerNetworking.DedicatedServerOptions]"
        printf 'ServerTitle=%s\n' "${SERVER_TITLE}"
        printf 'MaxPlayers=%s\n' "${MAX_PLAYERS}"
        printf 'SteamLoginToken=%s\n' "${STEAM_LOGIN_TOKEN}"
        printf 'TowerLoginToken=%s\n' "${TOWER_LOGIN_TOKEN}"
        echo
        echo "[Administration]"
        if [[ -n "${ADMIN_STEAM_IDS}" ]]; then
            local id
            IFS=',' read -ra ids <<< "${ADMIN_STEAM_IDS}"
            for id in "${ids[@]}"; do
                id="${id// /}"
                [[ -n "${id}" ]] && printf 'AdminSteamID=%s\n' "${id}"
            done
        fi
        echo
        echo "[DedicatedCondoOptions]"
        printf 'CondoAutoSave=%s\n' "${CONDO_AUTO_SAVE}"
        printf 'CondoBackupsEnabled=%s\n' "${CONDO_BACKUPS_ENABLED}"
        [[ -n "${CONDO_FILE}" ]] && printf 'CondoFile=%s\n' "${CONDO_FILE}"
    } > "${cfg}"
    echo "config: wrote ${cfg}"
}

launch() {
    local args=(
        "${CONDO_MAP}"
        -log
        "-Port=${PORT}"
        "-QueryPort=${QUERY_PORT}"
        -nosteamclient
    )
    [[ -n "${MULTIHOME}" ]] && args+=("-MULTIHOME=${MULTIHOME}")
    cd "${TU_HOME}"
    echo "launch: ${SERVER_BIN} ${args[*]}"
    exec "${SERVER_BIN}" "${args[@]}"
}

install_or_update
link_steamclient
render_config
launch
