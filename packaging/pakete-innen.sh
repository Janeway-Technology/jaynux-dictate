#!/usr/bin/env bash
# Laeuft IM Container von pakete-bauen.sh als Benutzer bau: ablegen (ablegen.sh) und als .pkg, .deb oder .rpm packen.
# Umgebung: FORMAT (arch|deb|rpm), VERSION.
set -euo pipefail
cd "$HOME"
beschreibung='Janeway Dictate: Spracherkennung offline (faster-whisper) fuer das Diktat von Jane'

if [ "$FORMAT" = arch ]; then
  # makepkg braucht einen beschreibbaren Ordner: Quelle kopieren
  cp -r /quelle "$HOME/quelle"
  cd "$HOME/quelle/packaging"
  PKGDEST=/ausgabe makepkg --nodeps --noconfirm -f >/dev/null
  exit 0
fi

. /quelle/packaging/ablegen.sh
stage="$HOME/stage"
dictate_ablegen /quelle "$stage"
# das venv haengt an genau dieser Python-Version
py="$(python3 -c 'import sys; print("%d.%d" % sys.version_info[:2])')"

if [ "$FORMAT" = deb ]; then
  naechste="$(python3 -c 'import sys; print("%d.%d" % (sys.version_info[0], sys.version_info[1] + 1))')"
  mkdir -p "$stage/DEBIAN"
  cat >"$stage/DEBIAN/control" <<X
Package: janeway-dictate
Version: $VERSION
Architecture: amd64
Maintainer: Janeway Technology <noreply@janeway.io>
Section: sound
Priority: optional
Homepage: https://janeway.io
Depends: python3 (>= $py), python3 (<< $naechste), python3-gi, python3-dbus, gir1.2-notify-0.7
Enhances: janeway-device
Description: $beschreibung
X
  dpkg-deb --root-owner-group -Zxz --build "$stage" "/ausgabe/janeway-dictate_${VERSION}_amd64.deb" >/dev/null
else
  top="$HOME/rpmbuild"
  mkdir -p "$top/SPECS"
  {
    cat <<X
Name: janeway-dictate
Version: $VERSION
Release: 1
Summary: $beschreibung
License: MIT
URL: https://janeway.io
Requires: python(abi) = $py, python3-gobject, python3-dbus, libnotify
Enhances: janeway-device
%global debug_package %{nil}
%global __strip /bin/true
%global __brp_python_bytecompile %{nil}
%global __requires_exclude_from ^/usr/lib/janeway-dictate/venv/.*$
%global __provides_exclude_from ^/usr/lib/janeway-dictate/venv/.*$

%description
$beschreibung

%install
cp -a $stage/usr %{buildroot}/

%files
X
    (cd "$stage" && find usr -type f -o -type l | sed 's|^|/|' | sort)
  } >"$top/SPECS/janeway-dictate.spec"
  rpmbuild -bb --quiet --define "_topdir $top" "$top/SPECS/janeway-dictate.spec"
  cp "$top"/RPMS/x86_64/janeway-dictate-"$VERSION"-1*.rpm /ausgabe/
fi
