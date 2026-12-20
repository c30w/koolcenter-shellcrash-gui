#!/bin/sh
VER=$(cat shellcrash/version | tr -d '\r\n')
OUT="shellcrash_koolcenter_v${VER}.tar.gz"
rm -f "$OUT"
tar -zcf "$OUT" shellcrash
echo "Built: $OUT"
