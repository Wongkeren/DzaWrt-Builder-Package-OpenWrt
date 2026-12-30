#!/bin/sh
# fw4 include (1.41.0-r1): sesudah firewall reload, pasang ulang
# accept TUN di dalam inet fw4 hanya bila tunnel sedang aktif.
exec /usr/lib/dzatunnel/firewall.sh fw4-include
