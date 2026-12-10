usage() {
  cat <<USAGE
usage: $PROG -n VAR [-f FILTER] ITEM

Reads a value from the Bitwarden item ITEM and prints it as an export
statement: eval "\$($PROG -n VAR ITEM)"

  -n VAR     variable to export (required)
  -f FILTER  jq filter selecting the value (default: .notes)
  ITEM       Bitwarden item name or id
USAGE
}

var=""
filter=".notes"

while getopts 'n:f:h' opt; do
  case "$opt" in
    n) var="$OPTARG" ;;
    f) filter="$OPTARG" ;;
    h) usage; exit 0 ;;
    *) usage >&2; exit 1 ;;
  esac
done
shift $((OPTIND - 1))
[[ $# -eq 1 && -n "$var" ]] || { usage >&2; exit 1; }

value="$(bw get item "$1" | jq -er "$filter")" \
  || die "failed to read '$filter' from item $1"

emit_export "$var" "$value"
