#!/bin/bash
set -eu
dir=$(mktemp -d)
swiftc Core/*.swift Tests/main.swift -o "$dir/tests"
"$dir/tests"
swiftc -frontend -parse App/*.swift Shared/*.swift Island/*.swift
