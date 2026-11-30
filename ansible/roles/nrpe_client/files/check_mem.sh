#!/usr/bin/env bash
# CloudShield — Nagios NRPE Memory Usage Check Plugin
set -euo pipefail

WARN=80
CRIT=95

while getopts "w:c:" opt; do
  case "$opt" in
    w) WARN="$OPTARG" ;;
    c) CRIT="$OPTARG" ;;
    *) exit 3 ;;
  esac
done

read -r TOTAL USED PCT < <(free -m | awk '/^Mem:/ { printf "%d %d %.1f\n", $2, $3, ($3/$2)*100 }')
INT_PCT=${PCT%.*}

PERF="mem_used=${USED}MB;;;$((0));${TOTAL} mem_pct=${PCT}%;${WARN};${CRIT};0;100"

if (( INT_PCT >= CRIT )); then
  echo "CRITICAL - Memory usage is ${PCT}% (${USED}/${TOTAL} MB) | ${PERF}"
  exit 2
elif (( INT_PCT >= WARN )); then
  echo "WARNING - Memory usage is ${PCT}% (${USED}/${TOTAL} MB) | ${PERF}"
  exit 1
else
  echo "OK - Memory usage is ${PCT}% (${USED}/${TOTAL} MB) | ${PERF}"
  exit 0
fi
