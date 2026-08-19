#!/usr/bin/env bash
set -euo pipefail

# Publish an internal HTML report or artifact to https://internal-artifacts.helixbi.io/<path>
# Usage: bin/fm-publish-artifact.sh <local-file-path> [destination-path]

if [ "$#" -lt 1 ]; then
  echo "Usage: $0 <local-file-path> [destination-path]" >&2
  exit 1
fi

LOCAL_FILE="$1"
DEST_PATH="${2:-}"

if [ ! -f "$LOCAL_FILE" ]; then
  echo "Error: Local file '$LOCAL_FILE' does not exist." >&2
  exit 1
fi

# Derive destination path if omitted
if [ -z "$DEST_PATH" ]; then
  DEST_PATH="$(basename "$LOCAL_FILE")"
fi

# Strip leading slashes
DEST_PATH="${DEST_PATH#/}"

# Determine content type
CONTENT_TYPE="application/octet-stream"
case "$LOCAL_FILE" in
  *.html|*.htm|*.aspx) CONTENT_TYPE="text/html; charset=utf-8" ;;
  *.pdf)  CONTENT_TYPE="application/pdf" ;;
  *.png)  CONTENT_TYPE="image/png" ;;
  *.jpg|*.jpeg) CONTENT_TYPE="image/jpeg" ;;
  *.svg)  CONTENT_TYPE="image/svg+xml" ;;
  *.json) CONTENT_TYPE="application/json; charset=utf-8" ;;
  *.txt|*.md) CONTENT_TYPE="text/plain; charset=utf-8" ;;
esac

BUCKET="converge-internal-artifacts"
TARGET_S3_URI="s3://${BUCKET}/${DEST_PATH}"

echo "Uploading '${LOCAL_FILE}' to '${TARGET_S3_URI}' (${CONTENT_TYPE})..."

aws s3 cp "$LOCAL_FILE" "$TARGET_S3_URI" \
  --content-type "$CONTENT_TYPE" \
  --cache-control "public, max-age=300, must-revalidate" \
  --quiet

LIVE_URL="https://internal-artifacts.helixbi.io/${DEST_PATH}"
echo "Live URL: ${LIVE_URL}"
