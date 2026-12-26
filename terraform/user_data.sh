#!/bin/bash
# Lightsail の初回起動時に root で実行される。
# メモリの少ないプランでも Rails と PostgreSQL が動くように、2GB のスワップを作る。
set -eu

if [ ! -f /swapfile ]; then
  fallocate -l 2G /swapfile
  chmod 600 /swapfile
  mkswap /swapfile
  swapon /swapfile
  echo "/swapfile none swap sw 0 0" >> /etc/fstab
fi
