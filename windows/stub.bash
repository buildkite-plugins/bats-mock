#!/usr/bin/env bash
# shellcheck disable=SC2154 # stub.bash supplies the real filesystem tools.
# Windows keeps a script with its original basename for plan lookup, including
# names already ending in .exe, alongside the native executable's companions.
BATS_MOCK_REAL_cp=$(which cp)
export BATS_MOCK_REAL_cp
BATS_MOCK_REAL_cygpath=$(command -v cygpath || :)
export BATS_MOCK_REAL_cygpath

_bats_mock_windows_install() {
  local program="$1" source="$2"
  local base="${1%.[eE][xX][eE]}"
  local script="${BATS_MOCK_BINDIR}/.scripts/${program}"
  local bash_path='' script_path root
  if [ -n "${BATS_MOCK_SHIM:-}" ]; then
    if [ ! -f "$BATS_MOCK_SHIM" ]; then
      echo 'BATS_MOCK_SHIM must name a Scoop-compatible shim executable' >&2
      return 1
    fi
    if [ -n "$BATS_MOCK_REAL_cygpath" ]; then
      # Convert the root before appending bin: MSYS maps /bin to /usr/bin.
      root=$("$BATS_MOCK_REAL_cygpath" -am /) || return
      if [ -f "${root%/}/git-bash.exe" ] && [ -f "${root%/}/bin/bash.exe" ]; then
        bash_path="${root%/}/bin/bash.exe"
      fi
    fi
  fi
  "$BATS_MOCK_REAL_mkdir" -p "${BATS_MOCK_BINDIR}/.scripts" || return
  "$BATS_MOCK_REAL_cp" -f "$source" "$script" || return
  # Bash-only users retain the script even without native-call prerequisites.
  if [ -z "$bash_path" ]; then
    "$BATS_MOCK_REAL_cp" -f "$source" "${BATS_MOCK_BINDIR}/${program}"
    return
  fi
  script_path=$("$BATS_MOCK_REAL_cygpath" -am "$script") || return
  case "$program" in
    *.[eE][xX][eE]) ;;
    *) "$BATS_MOCK_REAL_cp" -f "$source" "${BATS_MOCK_BINDIR}/${program}" || return ;;
  esac
  "$BATS_MOCK_REAL_cp" -f "$BATS_MOCK_SHIM" "${BATS_MOCK_BINDIR}/${base}.exe" || return
  printf 'path = "%s"\nargs = "%s"\n' "$bash_path" "$script_path" > "${BATS_MOCK_BINDIR}/${base}.shim"
}

_bats_mock_windows_remove() {
  local program="$1" base="${1%.[eE][xX][eE]}"
  if [ -f "${BATS_MOCK_BINDIR}/${base}.shim" ]; then
    "$BATS_MOCK_REAL_rm" -f "${BATS_MOCK_BINDIR}/${base}.exe" "${BATS_MOCK_BINDIR}/${base}.shim"
  fi
  "$BATS_MOCK_REAL_rm" -f "${BATS_MOCK_BINDIR}/${program}" "${BATS_MOCK_BINDIR}/.scripts/${program}"
}
