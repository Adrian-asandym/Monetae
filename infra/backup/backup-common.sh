#!/usr/bin/env bash
# Shared by the two entry points; never source the application's secret .env.
log() { printf '%s\n' "$*"; }
die() { log "ERROR: $*" >&2; exit 1; }

init_compose() {
    project_dir=$(realpath -e -- "$project_dir")
    env_file=${env_file:-$project_dir/.env}
    env_file=$(realpath -e -- "$env_file")
    [[ -f $project_dir/infra/docker-compose.yml ]] || die 'Compose file missing'
    local -a docker_args
    # Deliberate whitespace splitting, never eval. Use a wrapper for complex commands.
    read -r -a docker_args <<< "${docker_command:?Docker command must be configured}"
    ((${#docker_args[@]})) || die 'Empty Docker command'
    compose=("${docker_args[@]}" compose --env-file "$env_file" -f "$project_dir/infra/docker-compose.yml")
}

compose_exec() { "${compose[@]}" exec -T db "$@"; }
