#!/bin/zsh
# Usage: variant_shots.sh V0 ... Three shots and the texture-memory monitor for the current import variant.
cd "$(dirname "$0")/.."; P=$PWD; V=$1
./tools/run.sh scene=matrix size=32 mode=b2 layered=1 holes_sprites=1 x=60 y=20 frames=40 label=${V}_mx32 shot=$P/shots/${V}_matrix32.png | grep -v LOOK
./tools/run.sh scene=matrix size=96 mode=b2 layered=1 holes_sprites=1 x=60 y=20 frames=40 label=${V}_mx96 shot=$P/shots/${V}_matrix96.png | grep -v LOOK
./tools/run.sh scene=crossfade size=320 single=1 mode=b2 x=640 y=360 frames=40 label=${V}_bead320 shot=$P/shots/${V}_bead320.png | grep -v LOOK
