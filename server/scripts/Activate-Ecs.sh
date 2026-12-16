#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
exec >result.log 2>&1
previous=$1
release=$2
digest=$3
host=$4
root=/opt/devkit
next=$root/releases/$release
panel=(/www/server/panel/pyenv/bin/python "$PWD/PanelProjects.py")

exec 9>"$root/staging/deploy.lock"
flock -n 9 || { echo 'Another deployment is in progress.'; exit 1; }
[[ $(readlink -e "$root/current") == "$previous" && "$next" != "$previous" ]] ||
    { echo 'Release changed or already active.'; exit 1; }
test -x /opt/devkit/tools/Start-PanelApi.sh
if [[ $digest != rollback ]]; then
    "${panel[@]}" check
fi

if [[ $digest != rollback ]]; then
    echo "$digest  apis.tar.gz" | sha256sum --check
    mkdir -m 755 "$next"
    tar --no-same-owner --no-same-permissions -xzf apis.tar.gz -C "$next"
    chmod -R a+rX "$next"
    rm apis.tar.gz
fi
[[ $(readlink -e "$next") == "$next" ]]
for name in Application FileStorage Business; do
    test -s "$next/$name/Devkit.$name.Api.dll"
    test -s "$next/$name/database.json"
done
# Windows tar archives and early releases may have group/other write bits.
chmod -R go-w "$next" "$previous"

switch_release() {
    ln -sfnT "$1" current.new && mv -Tf current.new "$root/current" &&
        "${panel[@]}" restart
}

check_site() {
    local code
    code=$(curl -qsS --max-time 5 -o /dev/null -w '%{http_code}' \
        --connect-to "$host:12500:127.0.0.1:12500" "https://$host:12500/api/v1/$1") || return 1
    echo "$1 HTTP $code"
    [[ $code == "$2" ]]
}

check_services() {
    local port area
    for port in 12512 12513 12511; do
        [[ $(curl -qs --max-time 3 -o /dev/null -w '%{http_code}' "http://127.0.0.1:$port/health/ready") == 200 ]] || return 1
    done
    check_site auth/me 401 || return 1
    # Older releases only implement the loopback health endpoints.
    if [[ $1 != rollback ]]; then
        for area in identity storage system; do
            check_site "$area/health/ready" 204 || return 1
        done
    fi
}

wait_ready() {
    local deadline=$((SECONDS + 90))
    until check_services "$1"; do
        if (( SECONDS >= deadline )); then echo 'Health checks timed out.'; return 1; fi
        sleep 2
    done
}

restore_previous() {
    trap - EXIT
    echo "Activation failed. Restoring $previous"
    if switch_release "$previous" && wait_ready rollback; then
        echo 'Previous release restored.'
    else
        echo 'CRITICAL: restore failed. Check current and the BaoTa .NET projects immediately.'
    fi
    exit 1
}

echo "Switching $previous -> $next"
trap restore_previous EXIT
switch_release "$next"
wait_ready "$digest"
trap - EXIT
echo "Ready $next"
