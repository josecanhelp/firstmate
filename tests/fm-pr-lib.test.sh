#!/usr/bin/env bash
# shellcheck disable=SC1091
# Behavior test for the stat probe chain in bin/fm-pr-lib.sh.
#
# fm_pr_file_mode, fm_pr_file_device, fm_pr_file_link_count, and fm_pr_file_inode
# back PR-check trust validation: fm_pr_private_file_valid uses them to prove a
# task's check artifact is an ordinary single-link mode-0700 file on the state
# device before the watcher is allowed to execute it. Every one of those reads
# discards stderr, so a stat that cannot answer the format flags it is given
# degrades a security-relevant check into an unknown without announcing anything.
#
# The hazard is a GNU coreutils stat earlier on PATH (Homebrew coreutils, nix, or
# any PATH prepend) on a macOS host, where the BSD -f format flags are rejected.
# Each reader probes GNU flags first, then the BSD flags on PATH, then the pinned
# BSD binary, so this suite runs the readers with a GNU-shaped stat shadowing the
# real one and asserts the values still come back correct.
#
# Deliberately NOT covered, because it is not the design: a hostile PATH stat that
# answers in the format it is asked for is still believed. That was equally true
# before the chain and is out of scope here.
set -u

# shellcheck source=tests/lib.sh
. "$(dirname "${BASH_SOURCE[0]}")/lib.sh"

LIB="$ROOT/bin/fm-pr-lib.sh"

# A GNU coreutils stat standing in front of the BSD one: -c is answered
# correctly, and -f (--file-system on GNU) rejects the BSD format string as an
# unstattable operand, erroring on stderr and dumping filesystem lines on stdout.
write_gnu_shaped_stat() {
  local fakebin=$1
  cat > "$fakebin/stat" <<'SH'
#!/usr/bin/env bash
if [ "${1:-}" = -c ]; then
  format=$2
  target=$3
  case "$format" in
    %a) exec "${FM_TEST_REAL_STAT:?}" -f "%Lp" "$target" ;;
    %d) exec "${FM_TEST_REAL_STAT:?}" -f "%d" "$target" ;;
    %h) exec "${FM_TEST_REAL_STAT:?}" -f "%l" "$target" ;;
    %i) exec "${FM_TEST_REAL_STAT:?}" -f "%i" "$target" ;;
    *) printf 'stat: invalid directive %s\n' "$format" >&2; exit 1 ;;
  esac
fi
if [ "${1:-}" = -f ]; then
  printf 'stat: cannot read file system information for %s\n' "${2:-}" >&2
  printf '  File: "gnu-shaped-filesystem-dump"\n'
  printf '    ID: 0        Namelen: 255     Type: apfs\n'
  exit 1
fi
exit 1
SH
  chmod +x "$fakebin/stat"
}

# Read the four helpers plus the composed trust verdict through the library's own
# interface, with $fakebin first on PATH.
probe_under_shadowed_path() {
  local fakebin=$1 file=$2 device=$3
  PATH="$fakebin:$PATH" FM_TEST_REAL_STAT=/usr/bin/stat bash -c '
    set -u
    . "$1"
    printf "mode=%s\n" "$(fm_pr_file_mode "$2")"
    printf "device=%s\n" "$(fm_pr_file_device "$2")"
    printf "links=%s\n" "$(fm_pr_file_link_count "$2")"
    printf "inode=%s\n" "$(fm_pr_file_inode "$2")"
    printf "identity=%s\n" "$(fm_pr_file_identity "$2" || printf "REFUSED")"
    if fm_pr_private_file_valid "$2" 700 "$3"; then
      printf "valid=yes\n"
    else
      printf "valid=no\n"
    fi
  ' _ "$LIB" "$file" "$device"
}

field() {
  printf '%s\n' "$1" | sed -n "s/^$2=//p"
}

# --- the GNU-shadowing case ---------------------------------------------------

test_readers_survive_a_gnu_stat_on_path() {
  local dir fakebin file link probe
  local want_device want_inode dir_device bsd_probe gnu_probe

  if [ "$(uname)" != Darwin ]; then
    pass "not Darwin: the BSD fallback links are unreachable on this host, skipping"
    return
  fi

  dir=$(fm_test_tmproot fm-pr-lib-stat)
  fakebin=$(fm_fakebin "$dir")
  file="$dir/artifact"
  link="$dir/artifact-hardlink"

  # Ground truth established without stat wherever possible: the mode is the one
  # we set, the link count is the one we create, and the inode comes from ls -i.
  : > "$file"
  chmod 0700 "$file"
  # shellcheck disable=SC2012 # ls is the portable stat-free inode oracle here, and the fixture name is ours.
  want_inode=$(ls -i "$file" | awk '{print $1}')
  [ -n "$want_inode" ] || fail "could not establish an independent inode oracle"

  # Device has no stat-free oracle, so it is read once here on a clean PATH and
  # cross-checked against the containing directory, which is the same filesystem.
  want_device=$(/usr/bin/stat -f "%d" "$file")
  dir_device=$(/usr/bin/stat -f "%d" "$dir")
  [ -n "$want_device" ] || fail "could not establish a device oracle"
  [ "$want_device" = "$dir_device" ] \
    || fail "fixture file and its own directory must sit on one device, got '$want_device' vs '$dir_device'"
  case "$want_device" in
    '' | *[!0-9]*) fail "device oracle must be a plain number, got '$want_device'" ;;
  esac

  write_gnu_shaped_stat "$fakebin"

  # Assert the divergence itself, so a fake that stopped shadowing cannot let this
  # case pass vacuously. Under this PATH the BSD flags must fail and the GNU flags
  # must answer, which is exactly the split the chain exists to cross.
  bsd_probe=$(PATH="$fakebin:$PATH" FM_TEST_REAL_STAT=/usr/bin/stat \
    bash -c 'stat -f "%Lp" "$1" 2>/dev/null' _ "$file" || true)
  [ "$bsd_probe" != 700 ] \
    || fail "fake is not shadowing stat: a bare 'stat -f %Lp' still returned the real mode"
  gnu_probe=$(PATH="$fakebin:$PATH" FM_TEST_REAL_STAT=/usr/bin/stat \
    bash -c 'stat -c %a "$1" 2>/dev/null' _ "$file" || true)
  [ "$gnu_probe" = 700 ] \
    || fail "fake must answer GNU -c correctly, got '$gnu_probe'"

  probe=$(probe_under_shadowed_path "$fakebin" "$file" "$want_device") \
    || fail "probing the readers under a shadowed PATH failed outright"

  [ "$(field "$probe" mode)" = 700 ] \
    || fail "fm_pr_file_mode must return 700, got '$(field "$probe" mode)'"
  [ "$(field "$probe" device)" = "$want_device" ] \
    || fail "fm_pr_file_device must return $want_device, got '$(field "$probe" device)'"
  [ "$(field "$probe" links)" = 1 ] \
    || fail "fm_pr_file_link_count must return 1, got '$(field "$probe" links)'"
  [ "$(field "$probe" inode)" = "$want_inode" ] \
    || fail "fm_pr_file_inode must return $want_inode, got '$(field "$probe" inode)'"
  [ "$(field "$probe" identity)" = "$want_device:$want_inode" ] \
    || fail "fm_pr_file_identity must return $want_device:$want_inode, got '$(field "$probe" identity)'"
  [ "$(field "$probe" valid)" = yes ] \
    || fail "fm_pr_private_file_valid must accept a mode-0700 single-link file on the state device"

  pass "a GNU stat on PATH leaves all four readers and the composed trust verdict correct"

  # A second link must still be counted, so the link-count reader is answering
  # from the real inode rather than from a constant that happens to read as 1.
  ln "$file" "$link" || fail "could not create a hard link for the link-count case"
  probe=$(probe_under_shadowed_path "$fakebin" "$file" "$want_device") \
    || fail "probing the readers for the hard-linked case failed outright"
  [ "$(field "$probe" links)" = 2 ] \
    || fail "fm_pr_file_link_count must return 2 for a twice-linked file, got '$(field "$probe" links)'"
  [ "$(field "$probe" valid)" = no ] \
    || fail "fm_pr_private_file_valid must refuse a twice-linked file"
  pass "a hard-linked artifact is still counted and refused under a GNU stat on PATH"
}

# --- the clean host still works ----------------------------------------------
#
# The chain must also be correct with no shim at all, so a broken first link
# cannot pass this suite by being wrong the same way in both cases.

test_readers_are_correct_on_a_clean_path() {
  local dir file want_device want_inode out

  dir=$(fm_test_tmproot fm-pr-lib-clean)
  file="$dir/artifact"
  : > "$file"
  chmod 0700 "$file"
  # shellcheck disable=SC2012 # ls is the portable stat-free inode oracle here, and the fixture name is ours.
  want_inode=$(ls -i "$file" | awk '{print $1}')

  out=$(bash -c 'set -u; . "$1"; printf "%s %s %s\n" \
    "$(fm_pr_file_mode "$2")" "$(fm_pr_file_link_count "$2")" "$(fm_pr_file_inode "$2")"' \
    _ "$LIB" "$file")
  [ "$out" = "700 1 $want_inode" ] \
    || fail "on a clean PATH the readers must return '700 1 $want_inode', got '$out'"

  want_device=$(bash -c 'set -u; . "$1"; fm_pr_file_device "$2"' _ "$LIB" "$file")
  case "$want_device" in
    '' | *[!0-9]*) fail "fm_pr_file_device must return a plain number on a clean PATH, got '$want_device'" ;;
  esac
  bash -c 'set -u; . "$1"; fm_pr_private_file_valid "$2" 700 "$3"' _ "$LIB" "$file" "$want_device" \
    || fail "fm_pr_private_file_valid must accept the fixture on a clean PATH"

  pass "the readers and the composed trust verdict are correct on a clean PATH"
}

# --- lint ---------------------------------------------------------------------
#
# Delegated to bin/fm-lint.sh, the single owner of the lint definition (file set,
# pinned shellcheck version, options), rather than calling shellcheck directly.

test_shellcheck_clean() {
  local out
  command -v shellcheck >/dev/null 2>&1 || { pass "shellcheck not installed, skipping"; return; }
  out=$("$ROOT/bin/fm-lint.sh" "$LIB" "${BASH_SOURCE[0]}" 2>&1) \
    || fail "bin/fm-pr-lib.sh or this suite is not lint-clean under the pinned definition: $out"
  pass "bin/fm-pr-lib.sh and this suite are clean under bin/fm-lint.sh"
}

test_readers_survive_a_gnu_stat_on_path
test_readers_are_correct_on_a_clean_path
test_shellcheck_clean
