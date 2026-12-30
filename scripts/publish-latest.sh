#!/usr/bin/env bash
set -euo pipefail
# Cara pakai: publish-latest.sh <base-tag> <title> <notes-file> <artifact-prefix> <asset...>
# Tiap run menerbitkan Release baru bertag unik (tanggal WIB + run id).
# Release lama tidak pernah dihapus/ditimpa; penghapusan hanya manual pemilik repo.
# Release baru ditandai Latest (badge GitHub) secara eksplisit, supaya
# yang paling baru selalu tampil sebagai Latest. RELEASE_LATEST=false
# hanya untuk job pendamping (24.x saat run keduanya) agar tidak
# merebut badge dari release 25.x; feed dzawrt-feed-25.12 diterbitkan
# terpisah di workflow dan tetap bukan Latest.
BASE="${1#latest-}"; TITLE="$2"; NOTES="$3"; shift 4
[ "$#" -gt 0 ] || { echo "Tidak ada asset"; exit 1; }
LATEST="${RELEASE_LATEST:-true}"
case "$LATEST" in
  true|false) ;;
  *) echo "RELEASE_LATEST harus true atau false, bukan: $LATEST" >&2; exit 1 ;;
esac
stamp="$(TZ=Asia/Jakarta date +%Y%m%d-%H%M%S)"
suffix="$stamp"
if [ -n "${GITHUB_RUN_ID:-}" ]; then
  suffix="$suffix-run${GITHUB_RUN_ID}-${GITHUB_RUN_ATTEMPT:-1}"
fi
TAG="$BASE-$suffix"
n=2
while gh release view "$TAG" >/dev/null 2>&1; do
  TAG="$BASE-$suffix-$n"; n=$((n + 1))
done
# Badan catatan hanya berisi update package, tanpa link download;
# asset diunduh dari antarmuka Release GitHub.
gh release create "$TAG" "$@" --title "$TITLE" \
  --notes-file "$NOTES" --latest="$LATEST"
echo "Release baru terbit: $TAG (Latest: $LATEST)"
echo "Release lama tetap tersimpan, tidak dihapus."
