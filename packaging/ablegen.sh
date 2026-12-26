# shellcheck shell=bash
# Die eine Dateiliste der Engine janeway-dictate, fuer jaynux-dictate (janeway-linux-packages) und die Pakete der
# Download-Seite von Jane on Linux (pakete-bauen.sh: Arch, Debian, Fedora).
# WARUM das venv im Paket: faster-whisper/ctranslate2 gibt es in keiner Distribution als Paket. Es haengt an der
# Python-Version der Zielverteilung, darum baut jede Verteilung ihr Paket in ihrem eigenen Container.

# dictate_ablegen <quelle> <dest>: alles unter <dest>/usr; braucht python3 mit venv und Netz (pip)
dictate_ablegen() {
  local s="$1" dest="$2" L="$2/usr/lib/janeway-dictate" f
  # die Engine importiert die beiden Module neben sich
  for f in jt-dictate.py dictate_path.py dictate_config.py VERSION; do
    install -Dm644 "$s/$f" "$L/$f"
  done
  # D-Bus-Aktivierung (io.janeway.jaynux.Dictate1 und bis 2027-11-29 der alte Name de.jt.Dictate)
  for f in "$s"/dbus/*.service; do
    sed 's|@BIN@|/usr/bin/jt-dictate|' "$f" | install -Dm644 /dev/stdin "$dest/usr/share/dbus-1/services/$(basename "$f")"
  done
  python3 -m venv --system-site-packages "$L/venv"
  "$L/venv/bin/pip" install --no-cache-dir --quiet --disable-pip-version-check -r "$s/requirements.txt"
  # venv auf den Zielpfad umschreiben (gebaut unter <dest>)
  grep -rlF "$dest" "$L/venv" | xargs -r sed -i "s|$dest||g"
  find "$L/venv" -name __pycache__ -prune -exec rm -rf {} +
  install -Dm755 /dev/stdin "$dest/usr/bin/jt-dictate" <<'X'
#!/bin/sh
exec /usr/lib/janeway-dictate/venv/bin/python3 /usr/lib/janeway-dictate/jt-dictate.py "$@"
X
  install -Dm644 "$s/io.janeway.jaynux.Dictate.svg" "$dest/usr/share/icons/hicolor/scalable/apps/io.janeway.jaynux.Dictate.svg"
  # Kein Starter, kein Autostart: die Engine startet per D-Bus-Aktivierung, sobald Jane diktiert
}
