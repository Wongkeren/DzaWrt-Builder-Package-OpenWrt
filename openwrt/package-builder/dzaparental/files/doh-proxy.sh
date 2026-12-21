#!/bin/sh
# dzaparental 5.4 — proxy DoH internal milik dzaparental sendiri.
# Menggantikan ketergantungan pada paket/layanan https-dns-proxy:
# dzaparental tidak lagi menyentuh layanan itu sama sekali (tidak
# stop/disable/delete/commit), sehingga tidak ada trigger reload
# procd berantai yang membuat STB seperti gagal boot (r8-r9/5.3).
# Cara kerja persis https-dns-proxy: terima query DNS UDP di
# 127.0.0.1, teruskan sebagai POST application/dns-message (RFC 8484)
# ke URL DoH terpilih lewat curl (TLS terverifikasi ca-bundle),
# kembalikan jawaban DNS-nya. Bootstrap IP dipakai lewat
# curl --resolve agar hostname DoH tidak perlu DNS router
# (menghindari loop DNS). Instance dijalankan procd dzaparental.
#
# Pemakaian:
#   doh-proxy.sh serve <port> <url-doh> <bootstrap-ip-koma>
#   doh-proxy.sh handle            (internal, dipanggil socat per query)

case "$1" in
serve)
	port=$2; url=$3; boot=$4
	case "$port" in ''|*[!0-9]*) echo "port tidak sah" >&2; exit 1 ;; esac
	case "$url" in https://*) ;; *) echo "URL DoH harus https://" >&2; exit 1 ;; esac
	command -v socat >/dev/null 2>&1 || { echo "socat belum terpasang" >&2; exit 1; }
	command -v curl >/dev/null 2>&1 || { echo "curl belum terpasang" >&2; exit 1; }
	DZ_DOH_URL=$url DZ_DOH_BOOT=$boot
	export DZ_DOH_URL DZ_DOH_BOOT
	case "$0" in /*) self=$0 ;; *) self=$(pwd)/$0 ;; esac
	# Satu proses socat per instance; fork per query agar query
	# bersamaan tidak antre. Hanya loopback: upstream dnsmasq grup.
	exec socat -T 15 \
		"UDP4-LISTEN:$port,bind=127.0.0.1,reuseaddr,fork" \
		"EXEC:$self handle"
	;;
handle)
	# stdin = satu paket DNS mentah dari socat, stdout = jawaban.
	# Batas ukuran paket DNS UDP wajar; tolak yang kosong/raksasa.
	tmp=$(mktemp /tmp/parental-doh.XXXXXX) || exit 1
	trap 'rm -f "$tmp" "$tmp.out"' EXIT
	# dd count=1 membaca satu paket yang diteruskan socat tanpa
	# menunggu EOF (head akan menggantung di pipe socat).
	dd bs=4096 count=1 of="$tmp" 2>/dev/null
	size=$(wc -c < "$tmp")
	[ "$size" -ge 12 ] || exit 1
	url=$DZ_DOH_URL; boot=$DZ_DOH_BOOT
	[ -n "$url" ] || exit 1
	# Host dari URL untuk --resolve bootstrap (tanpa DNS router).
	host=${url#https://}; host=${host%%/*}; host=${host%%:*}
	set -- -sS --max-time 10 --connect-timeout 3 \
		-H 'Content-Type: application/dns-message' \
		-H 'Accept: application/dns-message' \
		--data-binary "@$tmp" -o "$tmp.out"
	# Bootstrap pertama yang sah (IPv4) dipakai; TLS tetap
	# memverifikasi sertifikat untuk hostname aslinya.
	for ip in $(echo "$boot" | tr ',' ' '); do
		case "$ip" in
		*[!0-9.]*|'') continue ;;
		*.*.*.*) set -- "$@" --resolve "$host:443:$ip"; break ;;
		esac
	done
	curl "$@" "$url" 2>/dev/null || exit 1
	[ -s "$tmp.out" ] || exit 1
	cat "$tmp.out"
	;;
*)
	echo "pemakaian: $0 serve <port> <url-doh> <bootstrap>" >&2
	exit 1
	;;
esac
