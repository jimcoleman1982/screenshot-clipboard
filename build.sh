#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc -swift-version 5 Sources/Watcher.swift Sources/main.swift -o .build/screenshot-clipboard
