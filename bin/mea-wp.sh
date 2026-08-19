#!/usr/bin/env bash
set -euo pipefail

# Helper to run WP-CLI commands against the local Mea WordPress site.
# Usage: bin/mea-wp.sh [wp-cli-args...]
#
# Every command against this site takes ~30s to bootstrap: WPML plus ~40 active
# plugins load on each invocation. That is normal. Allow at least 120s before
# treating a command as hung.
#
# Prefers the system wp-cli. It needs two PHP flags because the homebrew binary is
# a bare phar that ignores WP_CLI_PHP_ARGS, homebrew PHP defaults its MySQL socket
# to /tmp/mysql.sock, and its 128M memory limit is exhausted by WPML.
# Falls back to the copy Local bundles.

LOCAL_SITE_PATH="${MEA_WP_PATH:-/Users/jose/Local Sites/mea-platform-website/app/public}"
LOCAL_RUN_DIR="/Users/jose/Library/Application Support/Local/run/R4v2NCEy9"
LOCAL_MYSQL_SOCK="$LOCAL_RUN_DIR/mysql/mysqld.sock"
LOCAL_PHP_BIN="$HOME/Library/Application Support/Local/lightning-services/php-8.2.29+0/bin/darwin-arm64/bin"
LOCAL_MYSQL_BIN="$HOME/Library/Application Support/Local/lightning-services/mysql-8.4.0/bin/darwin-arm64/bin"
BUNDLED_WP_BIN="/Applications/Local.app/Contents/Resources/extraResources/bin/wp-cli/posix"

SYSTEM_WP="$(command -v wp 2>/dev/null || true)"
SYSTEM_PHP="$(command -v php 2>/dev/null || true)"

if [[ -n "$SYSTEM_WP" && -n "$SYSTEM_PHP" && -S "$LOCAL_MYSQL_SOCK" ]]; then
	export WP_CLI_DISABLE_AUTO_CHECK_UPDATE=1
	exec "$SYSTEM_PHP" \
		-d mysqli.default_socket="$LOCAL_MYSQL_SOCK" \
		-d pdo_mysql.default_socket="$LOCAL_MYSQL_SOCK" \
		-d memory_limit=1G \
		"$SYSTEM_WP" --path="$LOCAL_SITE_PATH" "$@"
fi

export MYSQL_HOME="$LOCAL_RUN_DIR/conf/mysql"
export PHPRC="$LOCAL_RUN_DIR/conf/php"
export WP_CLI_CONFIG_PATH="/Applications/Local.app/Contents/Resources/extraResources/bin/wp-cli/config.yaml"
export WP_CLI_DISABLE_AUTO_CHECK_UPDATE=1
export PATH="$LOCAL_PHP_BIN:$LOCAL_MYSQL_BIN:$BUNDLED_WP_BIN:$PATH"

exec wp --path="$LOCAL_SITE_PATH" "$@"
