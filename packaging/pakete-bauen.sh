#!/usr/bin/env bash
# Baut janeway-dictate als Arch-, Debian- (13) oder Fedora-Paket (43) in einem Wegwerf-Container der Zielverteilung.
# WARUM je Verteilung ein eigener Container: das venv im Paket haengt an deren Python-Version.
#
# Aufruf:  packaging/pakete-bauen.sh arch|deb|rpm [ausgabe-ordner]
set -euo pipefail

format="${1:?arch, deb oder rpm}"
hier="$(cd "$(dirname "$0")" && pwd)"
repo="$(cd "$hier/.." && pwd)"
ziel="${2:-$hier}"
mkdir -p "$ziel"
ziel="$(cd "$ziel" && pwd)"
version="$(tr -d '[:space:]' < "$repo/VERSION")"
uid="$(id -u)"
gid="$(id -g)"

case "$format" in
  arch)
    bild=archlinux:latest
    vorbereiten='pacman -Sy --noconfirm --needed base-devel python python-pip python-gobject python-dbus libnotify >/dev/null'
    ;;
  deb)
    bild=debian:13
    vorbereiten='apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends python3 python3-venv python3-pip python3-gi python3-dbus gir1.2-notify-0.7 ca-certificates dpkg-dev >/dev/null'
    ;;
  rpm)
    bild=fedora:43
    vorbereiten='dnf -y -q install python3 python3-pip python3-gobject python3-dbus libnotify rpm-build util-linux ca-certificates >/dev/null'
    ;;
  *) echo "Format: arch, deb oder rpm" >&2; exit 2 ;;
esac

docker run --rm --cpus=4 --memory=6g \
  -v "$repo:/quelle:ro" -v "$ziel:/ausgabe" \
  -e FORMAT="$format" -e VERSION="$version" \
  "$bild" bash -euo pipefail -c "
    $vorbereiten
    groupadd -g $gid bau 2>/dev/null || true
    useradd -u $uid -g $gid -m bau
    su bau -c 'FORMAT=$format VERSION=$version bash -euo pipefail /quelle/packaging/pakete-innen.sh'
  "
ls -la "$ziel"/janeway-dictate*"$version"*
