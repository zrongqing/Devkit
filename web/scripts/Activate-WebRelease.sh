#!/usr/bin/env bash
set -eu
umask 022

release_id=${1:-}
if [[ ! "$release_id" =~ ^[0-9a-f]{32}$ ]]; then
    printf 'Invalid release ID.\n' >&2
    exit 1
fi

root=${2:-/var/www/devkit}
if [[ ! "$root" =~ ^(/[A-Za-z0-9._-]+)+$ || "$root" =~ /\.{1,2}(/|$) ]]; then
    printf 'Invalid release directory.\n' >&2
    exit 1
fi

archive="$HOME/.devkit-web-$release_id.tar.gz"
release="$root/releases/$release_id"
next_link="$root/.current-$release_id"

exec 9>"$root/.publish.lock"
flock -x 9
mkdir -p "$root/releases"

cleanup() {
    rm -f -- "$archive" "$next_link"
}
trap cleanup EXIT

mkdir "$release"
tar -xzf "$archive" -C "$release" --no-same-permissions --no-same-owner
test -s "$release/index.html"

ln -s "releases/$release_id" "$next_link"
mv -Tf -- "$next_link" "$root/current"
printf 'Activated %s\n' "$release_id"
