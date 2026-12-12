#!/bin/bash
df -h / | tail -1
sudo rm -rf /usr/share/dotnet /usr/local/lib/android /opt/ghc /usr/local/.ghcup /opt/hostedtoolcache/CodeQL /usr/local/share/boost /usr/share/swift || true
sudo docker image prune -af >/dev/null 2>&1 || true
df -h / | tail -1
