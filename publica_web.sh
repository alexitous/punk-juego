#!/bin/bash
# exporta la version web (con YA=1 usa la que ya esta en salida/web) y la publica en https://alexitous.github.io/punk-juego/ (rama gh-pages, un solo commit)
set -e; cd "$(dirname "$0")"; [ -n "$YA" ] || ./exporta_web.sh; W=$(mktemp -d); cp -r salida/web/. "$W"; cd "$W"
git init -q -b gh-pages; git add -A; git commit -qm "Web $(date '+%F %H:%M')"; git push -qf https://github.com/alexitous/punk-juego.git gh-pages 2>&1 | grep -v "^remote" || true; rm -rf "$W"; echo publicado
