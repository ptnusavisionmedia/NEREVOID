#!/bin/bash
# Pembungkus Godot headless: jalankan_godot.sh <berkas_log> <res://skrip.gd> [argumen...] (env NV2_WORK diteruskan); menulis kode keluar di baris terakhir log
cd "$(dirname "$0")/../.."
log=$1; shift
s=$1; shift
timeout 1500 "D:/Godot/Engine/Godot_v4.8-stable_win64_console.exe" --headless --path . --script $s "$@" > "$log" 2>&1
echo "exit=$?" >> "$log"
