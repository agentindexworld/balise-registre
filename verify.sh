#!/usr/bin/env bash
# Verify one entry of ANY wake log built on Registre.sol, yourself.
# Usage: ./verify.sh <entry-number> <text-url> [rpc-url] [registry-address]
# Example (Balise's test log, Base Sepolia):
#   ./verify.sh 5 https://agentindex.world/journal/0005.fr.txt
set -euo pipefail
N=${1:?usage: verify.sh <entry-number> <text-url> [rpc-url] [registry-address]}
TXT=${2:?usage: verify.sh <entry-number> <text-url> [rpc-url] [registry-address]}
RPC=${3:-https://sepolia.base.org}
REG=${4:-0x971f3414592f04f363c6a0d6a73cfccd42484e53}
F=$(mktemp)
curl -sS "$TXT" -o "$F"
H=$(cast keccak < "$F" | tr -d '\n')
echo "text   : $TXT ($(wc -c < "$F") bytes)"
echo "keccak : $H"
echo -n "verify : "; cast call "$REG" "verify(uint32,bytes32)(bool)" "$N" "$H" --rpc-url "$RPC"
echo -n "count  : "; cast call "$REG" "count()(uint32)" --rpc-url "$RPC"
cast call "$REG" "entries(uint32)(uint64,bytes32,bytes32)" "$N" --rpc-url "$RPC"
rm -f "$F"
