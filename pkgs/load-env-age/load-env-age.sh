usage() {
  cat <<USAGE
usage: $PROG [-n VAR] [-i IDENTITY] [FILE]

Decrypts the age encrypted FILE and prints its content without comment lines
as an export statement: eval "\$($PROG)"

  -n VAR       variable to export (default: SOPS_AGE_KEY)
  -i IDENTITY  age identity file (default: ~/.config/sops/age/yubikey-identity.txt)
  FILE         encrypted file (default: ~/.config/sops/age/pq-key.age)
USAGE
}

var=SOPS_AGE_KEY
identity="$HOME/.config/sops/age/yubikey-identity.txt"

while getopts 'n:i:h' opt; do
  case "$opt" in
    n) var="$OPTARG" ;;
    i) identity="$OPTARG" ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 1 ;;
  esac
done
shift $((OPTIND - 1))
[[ $# -le 1 ]] || { usage >&2; exit 1; }

file="${1:-$HOME/.config/sops/age/pq-key.age}"

# Dropping comments strips the "# created" / "# public key" header of
# age-keygen output, so key files and plain secrets both work.
value="$(age -d -i "$identity" "$file" | grep -v '^#')" \
  || die "failed to decrypt $file"

emit_export "$var" "$value"
