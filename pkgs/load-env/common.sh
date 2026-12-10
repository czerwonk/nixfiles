# Shared contract of all load-env-* loaders: they print `export VAR=value`
# lines on stdout, meant to be used as `eval "$(load-env-<backend> ...)"`.
# On failure nothing is printed, so a failed eval never half-sets the env.

die() {
  printf '%s: %s\n' "$PROG" "$1" >&2
  exit 1
}

emit_export() {
  local var="$1" value="$2"
  [[ "$var" =~ ^[A-Za-z_][A-Za-z0-9_]*$ ]] || die "invalid variable name: '$var'"
  [[ -n "$value" ]] || die "empty value for $var"
  printf 'export %s=%q\n' "$var" "$value"
}
