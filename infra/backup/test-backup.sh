#!/usr/bin/env bash
# Uses only the dedicated development stack. Requires the unchanged synthetic .env.example.
# shellcheck disable=SC2016
set -euo pipefail
umask 077
project_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$project_dir"
export COMPOSE_PROJECT_NAME=monetae-t703 MONETAE_DB_PORT=5446
compose=(docker compose -f infra/docker-compose.yml -f infra/docker-compose.dev.yml)
[[ -f .env ]] || { echo 'Copy .env.example to .env first' >&2; exit 1; }
cmp -s .env .env.example || { echo 'Test requires unchanged .env.example credentials' >&2; exit 1; }
[[ -z $("${compose[@]}" ps -aq) ]] || { echo 'Dedicated test stack already exists; stop it first' >&2; exit 1; }
work_dir=$(mktemp -d /tmp/monetae-t703.XXXXXXXX)
cleanup() {
    local status=$?
    trap - EXIT
    "${compose[@]}" down -v || status=1
    find "$work_dir" -depth -delete || status=1
    exit "$status"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM
"${compose[@]}" up -d --wait db
(cd services/api && MONETAE_DATABASE_URL=postgresql+psycopg://monetae:change-me@127.0.0.1:5446/monetae uv run alembic upgrade head)
"${compose[@]}" exec -T db sh -c 'psql -X -U "$POSTGRES_USER" -d "$POSTGRES_DB" -v ON_ERROR_STOP=1' <<'SQL'
INSERT INTO users (id,email,report_currency) VALUES ('70300000-0000-0000-0000-000000000001','backup-test@example.test','PEN');
INSERT INTO accounts (id,user_id,name,type,currency) VALUES ('70300000-0000-0000-0000-000000000002','70300000-0000-0000-0000-000000000001','Synthetic backup account','cash','PEN');
INSERT INTO transactions (id,user_id,account_id,currency,kind,amount,occurred_at,status,title,fx_rate_to_base,fx_rate_source,source) VALUES ('70300000-0000-0000-0000-000000000003','70300000-0000-0000-0000-000000000001','70300000-0000-0000-0000-000000000002','PEN','income',10,now(),'posted','Synthetic transaction',1,'manual','web');
INSERT INTO budgets (id,user_id,name,period,start_on,amount,currency,scope) VALUES ('70300000-0000-0000-0000-000000000004','70300000-0000-0000-0000-000000000001','Synthetic budget','monthly','2026-10-01',100,'PEN','all');
INSERT INTO goals (id,user_id,name,kind,target_amount,currency) VALUES ('70300000-0000-0000-0000-000000000005','70300000-0000-0000-0000-000000000001','Synthetic goal','save',100,'PEN');
SQL
backup=(bash infra/backup/monetae-backup.sh --backup-dir "$work_dir/backups")
verify=(bash infra/backup/monetae-backup-verify.sh)
for day in {0..34}; do
    now=$(date -u -d "2026-10-01 + $day days" '+%F 03:30:00')
    MONETAE_BACKUP_NOW=$now "${backup[@]}" > "$work_dir/backup.log"
done
[[ $(find "$work_dir/backups/daily" -name '*.dump' | wc -l) -eq 7 ]]
[[ $(find "$work_dir/backups/weekly" -name '*.dump' | wc -l) -eq 4 ]]
actual=$(find "$work_dir/backups/weekly" -name '*.dump' -printf '%f\n' | sort)
expected=$(printf 'monetae-%sT033000.dump\n' 20261011 20261018 20261025 20261101)
[[ $actual == "$expected" ]]
actual=$(find "$work_dir/backups/daily" -name '*.dump' -printf '%f\n' | sort)
expected=$(printf 'monetae-%sT033000.dump\n' 20261029 20261030 20261031 20261101 20261102 20261103 20261104)
[[ $actual == "$expected" ]]
[[ -z $(find "$work_dir/backups" -type d ! -perm 700 -print) ]]
[[ -z $(find "$work_dir/backups" -type f ! -perm 600 -print) ]]
echo 'PASS: 35 days, exactly 7 daily + 4 weekly, correct dates, files 600/directories 700'
dump="$work_dir/backups/daily/monetae-20261104T033000.dump"
"${verify[@]}" "$dump" | tee "$work_dir/verify.log"
for table in users accounts transactions budgets goals; do
    rg -x "$table=1" "$work_dir/verify.log" > /dev/null
done
assert_no_temporary_db() {
    local remaining
    remaining=$("${compose[@]}" exec -T db sh -c 'psql -X -U "$POSTGRES_USER" -d template1 -Atc "SELECT count(*) FROM pg_database WHERE datname LIKE '\''monetae_restore_check_%'\''"')
    [[ $remaining == 0 ]]
}
assert_no_temporary_db
echo 'PASS: restored five populated tables; no temporary database remains'
snapshot() { find "$work_dir/backups" -name '*.dump' -type f -exec sha256sum {} + | sort; }
snapshot > "$work_dir/before"
"${compose[@]}" stop db
if MONETAE_BACKUP_NOW='2026-11-05 03:30:00' "${backup[@]}" > "$work_dir/failure.log" 2>&1; then
    echo 'FAIL: stopped container accepted' >&2; exit 1
fi
snapshot > "$work_dir/after"
cmp "$work_dir/before" "$work_dir/after"
[[ -z $(find "$work_dir/backups" -name '.pending.*' -print) ]]
echo 'PASS: stopped container returns nonzero; no deletion or partial archive'
"${compose[@]}" up -d --wait db
cat > "$work_dir/docker-corrupt" <<'WRAPPER'
#!/usr/bin/env bash
if [[ ${*: -1} == pg_dump* ]]; then printf 'invalid archive'; exit 0; fi
exec docker "$@"
WRAPPER
cat > "$work_dir/docker-empty" <<'WRAPPER'
#!/usr/bin/env bash
if [[ ${*: -1} == pg_dump* ]]; then exit 0; fi
exec docker "$@"
WRAPPER
chmod 700 "$work_dir/docker-corrupt" "$work_dir/docker-empty"
for kind in corrupt empty; do
    if MONETAE_BACKUP_NOW='2026-11-05 03:30:00' "${backup[@]}" --docker "$work_dir/docker-$kind" > "$work_dir/$kind.log" 2>&1; then
        echo "FAIL: $kind dump accepted" >&2; exit 1
    fi
    snapshot > "$work_dir/after"
    cmp "$work_dir/before" "$work_dir/after"
done
echo 'PASS: empty/corrupt dump rejected without rotation'
"${compose[@]}" exec -T db sh -c 'pg_dump -U "$POSTGRES_USER" -d "$POSTGRES_DB" -Fc --exclude-table=goals --exclude-table=goal_transactions' > "$work_dir/incomplete.dump"
if "${verify[@]}" "$work_dir/incomplete.dump" > "$work_dir/failed-verify.log" 2>&1; then
    echo 'FAIL: missing key table accepted' >&2; exit 1
fi
assert_no_temporary_db
echo 'PASS: failed verification removes temporary database'
echo 'All backup integration checks passed'
