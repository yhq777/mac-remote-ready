#!/bin/sh
set -eu
cd "$(dirname "$0")/.."
for script in ./*.sh tests/*.sh; do sh -n "$script"; done
sh tests/report.sh
sh tests/trial.sh
