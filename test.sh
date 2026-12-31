#!/bin/sh
set -eu
cd "$(dirname "$0")"
mkdir -p .build
swiftc -swift-version 5 Sources/Watcher.swift tests/main.swift -o .build/test
.build/test
