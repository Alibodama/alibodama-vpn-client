#!/bin/sh
# Starts the core. The data folder is the volume /var/lib/alibodma-vpn.
# The first start opens the panel and the proxy to the network
# (alibodma-vpn-core -setup-server) and prints the logins.
set -eu

data=/var/lib/alibodma-vpn
mkdir -p "$data"
if [ ! -f "$data/config.json" ]; then
  alibodma-vpn-core -data-dir "$data" -setup-server=-
fi
exec alibodma-vpn-core -plain -data-dir "$data"
