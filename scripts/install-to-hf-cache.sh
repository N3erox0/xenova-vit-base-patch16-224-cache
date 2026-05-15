#!/usr/bin/env bash
set -euo pipefail

ARCHIVE="${1:-dist/vit-base-patch16-224-main.tar.gz}"
TARGET="${2:-$HOME/.cache/huggingface/hub/models--Xenova--vit-base-patch16-224/snapshots}"

mkdir -p "$TARGET"
tar -xzf "$ARCHIVE" -C "$TARGET"
ls -lh "$TARGET/main" "$TARGET/main/onnx"
