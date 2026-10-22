#!/usr/bin/env bash
# Variables in single-quoted sh commands expand inside the database container.
# shellcheck disable=SC2016
set -euo pipefail
umask 077
# shellcheck source=infra/backup/backup-common.sh
source "$(dirname -- "${BASH_SOURCE[0]}")/backup-common.sh"
project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
env_file=''
backup_dir=/var/backups/monetae
keep_daily=7
keep_weekly=4
weekly_day=7
docker_command=docker
usage() {
    log 'Usage: monetae-backup.sh [--project-dir DIR] [--env-file FILE] [--backup-dir DIR] [--keep-daily N] [--keep-weekly N] [--weekly-day 1..7] [--docker "COMMAND"]'
    log 'Defaults: script repository root, PROJECT/.env, /var/backups/monetae, 7 daily, 4 weekly, Sunday (7), docker. MONETAE_BACKUP_NOW overrides Lima time for tests only.'
}
while (($#)); do
    case $1 in
        --help|-h) usage; exit 0 ;;
        --project-dir|--env-file|--backup-dir|--keep-daily|--keep-weekly|--weekly-day|--docker)
            (($# >= 2)) || die "Missing value for $1"
            case $1 in
                --project-dir) project_dir=$2 ;; --env-file) env_file=$2 ;;
                --backup-dir) backup_dir=$2 ;; --keep-daily) keep_daily=$2 ;;
                --keep-weekly) keep_weekly=$2 ;; --weekly-day) weekly_day=$2 ;;
                --docker) docker_command=$2 ;;
            esac
            shift 2 ;;
        *) die "Unknown option: $1" ;;
    esac
done
[[ $keep_daily =~ ^[1-9][0-9]{0,5}$ && $keep_weekly =~ ^[1-9][0-9]{0,5}$ ]] || die 'Retention must be a positive integer (max 999999)'
[[ $weekly_day =~ ^[1-7]$ ]] || die 'Weekly day must be 1..7'
init_compose
[[ ! -L $backup_dir ]] || die 'Backup directory must not be a symbolic link'
backup_dir=$(realpath -m -- "$backup_dir")
case $backup_dir/ in "$project_dir/"*) die 'Backup directory must be outside the repository' ;; esac
# This must be a host directory, never a Docker volume or bind-mounted container path.
for dir in "$backup_dir" "$backup_dir/daily" "$backup_dir/weekly"; do
    [[ ! -L $dir ]] || die 'Backup directories must not be symbolic links'
    mkdir -p -- "$dir"
    chmod 700 -- "$dir"
done
exec 9>"$backup_dir/.backup.lock"
flock -n 9 || die 'Another backup is running'
date_args=()
if [[ -n ${MONETAE_BACKUP_NOW:-} ]]; then date_args=(--date="$MONETAE_BACKUP_NOW"); fi
stamp=$(TZ=America/Lima date "${date_args[@]}" +%Y%m%dT%H%M%S)
weekday=$(TZ=America/Lima date "${date_args[@]}" +%u)
final="$backup_dir/daily/monetae-$stamp.dump"
[[ ! -e $final && ! -L $final ]] || die 'A backup with this timestamp already exists'
temporary=''
weekly_temporary=''
cleanup() {
    local status=$?
    trap - EXIT
    [[ -z $temporary ]] || rm -f -- "$temporary"
    [[ -z $weekly_temporary ]] || rm -f -- "$weekly_temporary"
    if ((status != 0)); then log 'ERROR: Backup failed; retention was not completed' >&2; fi
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
temporary=$(mktemp "$backup_dir/daily/.pending.XXXXXXXX")
log 'Creating PostgreSQL custom archive'
compose_exec sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc' > "$temporary"
[[ -s $temporary ]] || die 'Empty backup'
log 'Validating archive table of contents'
compose_exec pg_restore --list < "$temporary" > /dev/null
chmod 600 -- "$temporary"
mv -- "$temporary" "$final"
temporary=''
log "Daily backup ready: monetae-$stamp.dump"
if [[ $weekday == "$weekly_day" ]]; then
    weekly_temporary=$(mktemp "$backup_dir/weekly/.pending.XXXXXXXX")
    cp -- "$final" "$weekly_temporary"
    chmod 600 -- "$weekly_temporary"
    mv -- "$weekly_temporary" "$backup_dir/weekly/monetae-$stamp.dump"
    weekly_temporary=''
    log 'Weekly copy ready'
fi
rotate() {
    local directory=$1 keep=$2 name sorted index=0
    local -a names=()
    # Only regular files with our exact final filename can be removed; never recurse.
    sorted=$(find "$directory" -maxdepth 1 -type f -printf '%f\n' | LC_ALL=C sort -r)
    mapfile -t names <<< "$sorted"
    for name in "${names[@]}"; do
        [[ $name =~ ^monetae-[0-9]{8}T[0-9]{6}\.dump$ ]] || continue
        index=$((index + 1))
        if ((index > keep)); then rm -- "$directory/$name"; fi
    done
    log "Retention complete: ${directory##*/}, keep $keep"
}
rotate "$backup_dir/daily" "$keep_daily"
rotate "$backup_dir/weekly" "$keep_weekly"
log 'Backup succeeded'
