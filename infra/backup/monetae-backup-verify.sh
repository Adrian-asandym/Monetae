#!/usr/bin/env bash
# Variables in single-quoted sh commands expand inside the database container.
# shellcheck disable=SC2016
set -euo pipefail
umask 077
# shellcheck source=infra/backup/backup-common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/backup-common.sh"
project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
env_file=''
docker_command=docker
dump=''
while (($#)); do
    case $1 in
        --help|-h)
            log 'Usage: monetae-backup-verify.sh DUMP [--project-dir DIR] [--env-file FILE] [--docker "COMMAND"]'
            log 'Defaults: script repository root, PROJECT/.env, docker. Restores only into a new temporary database.'
            exit 0 ;;
        --project-dir|--env-file|--docker)
            (($# >= 2)) || die "Missing value for $1"
            case $1 in
                --project-dir) project_dir=$2 ;; --env-file) env_file=$2 ;; --docker) docker_command=$2 ;;
            esac
            shift 2 ;;
        --*) die "Unknown option: $1" ;;
        *) [[ -z $dump ]] || die 'Only one dump is allowed'; dump=$1; shift ;;
    esac
done
[[ -n $dump && -f $dump && -s $dump ]] || die 'A nonempty dump file is required'
init_compose
temporary_db="monetae_restore_check_$$"
created=false
cleanup() {
    local status=$?
    trap - EXIT
    if [[ $created == true ]]; then
        if compose_exec sh -c 'dropdb -U "$POSTGRES_USER" --maintenance-db=template1 --force "$1"' sh "$temporary_db"; then
            log 'Temporary database removed'
        else
            log "ERROR: Could not remove $temporary_db; remove it manually" >&2
            status=1
        fi
    fi
    if ((status != 0)); then log 'ERROR: Restore verification failed' >&2; fi
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
log 'Validating archive table of contents'
compose_exec pg_restore --list < "$dump" > /dev/null
log "Creating temporary database: $temporary_db"
# Never adopt or drop an existing database if creation fails.
compose_exec sh -c 'createdb -U "$POSTGRES_USER" --maintenance-db=template1 --template=template0 "$1"' sh "$temporary_db"
created=true
log 'Restoring archive into temporary database'
compose_exec sh -c 'pg_restore -U "$POSTGRES_USER" -d "$1" --exit-on-error --no-owner --no-privileges' sh "$temporary_db" < "$dump"
log 'Row counts (includes soft-deleted records)'
compose_exec sh -c 'psql -X -U "$POSTGRES_USER" -d "$1" -v ON_ERROR_STOP=1 -At' sh "$temporary_db" <<'SQL'
SELECT 'users=' || count(*) FROM public.users;
SELECT 'accounts=' || count(*) FROM public.accounts;
SELECT 'transactions=' || count(*) FROM public.transactions;
SELECT 'budgets=' || count(*) FROM public.budgets;
SELECT 'goals=' || count(*) FROM public.goals;
SQL
log 'Restore verification succeeded'
