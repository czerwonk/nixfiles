usage() {
  cat >&2 <<EOF
Usage: update-images [--check] [--major] [DIR]

Updates every container image (image = "..." or fooImage = "...") in the Nix files below DIR (default: nixos/services)
to the newest tag of the same form and major version (e.g. v1.2.3 -> v1.4.0, 1.2-alpine ->
1.3-alpine) and pins it to its registry digest, as <repo>:<tag>@sha256:<digest>. Tags without a
version (latest, alpine) only get their digest updated. Newer major versions are only reported.

  --major   also update to newer major versions
  --check   change nothing, report outdated digests and newer tags, exit 1 on outdated digests
EOF
  exit 2
}

check=false
major=false
dir="nixos/services"
while [[ $# -gt 0 ]]; do
  case "$1" in
    --check) check=true ;;
    --major) major=true ;;
    -h | --help) usage ;;
    -*) usage ;;
    *) dir="$1" ;;
  esac
  shift
done

[[ -d "$dir" ]] || { echo "no such directory: $dir" >&2; exit 2; }

# image = "...", fooImage = "..." or containers.foo.image = "..."
image_re='^([[:space:]]*([[:alnum:]_."-]+\.)?[[:alnum:]_]*[iI]mage[[:space:]]*=[[:space:]]*")([^"]+)(".*)$'
# a tag split into text before the version, the dotted version and text after it
tag_re='^([^0-9]*)([0-9]+(\.[0-9]+)*)(.*)$'
failed=0

# Prints the newest of the tags on stdin that has the same prefix, number of version parts and
# suffix as tag $1 (and with $2 = same-major the same major version); prints $1 if none is newer
# or $1 has no version (latest, alpine).
newest_tag() {
  local tag="$1" scope="$2" prefix version suffix parts candidate current_major candidate_major
  if ! [[ "$tag" =~ $tag_re ]]; then
    cat >/dev/null
    echo "$tag"
    return
  fi
  prefix="${BASH_REMATCH[1]}"
  version="${BASH_REMATCH[2]}"
  suffix="${BASH_REMATCH[4]}"
  parts="${version//[^.]/}"

  {
    echo "$tag"
    while IFS= read -r candidate; do
      [[ "$candidate" =~ $tag_re ]] || continue
      [[ "${BASH_REMATCH[1]}" == "$prefix" && "${BASH_REMATCH[4]}" == "$suffix" ]] || continue
      [[ "${BASH_REMATCH[2]//[^.]/}" == "$parts" ]] || continue
      current_major="${version%%.*}"
      candidate_major="${BASH_REMATCH[2]%%.*}"
      if [[ "$scope" == same-major && "$candidate_major" != "$current_major" ]]; then
        continue
      fi
      # date tags (2021.12.16) next to semantic versions sort as newer but are usually old builds
      if ((${#current_major} < 4 && ${#candidate_major} >= 4)); then
        continue
      fi
      echo "$candidate"
    done
  } | sort -V | tail -n 1
}

while IFS= read -r -d '' file; do
  out="$(mktemp)"
  changed=false
  while IFS= read -r line || [[ -n "$line" ]]; do
    if [[ "$line" =~ $image_re ]]; then
      prefix="${BASH_REMATCH[1]}"
      ref="${BASH_REMATCH[3]%%@*}"
      suffix="${BASH_REMATCH[4]}"
      old_digest=""
      [[ "${BASH_REMATCH[3]}" == *@* ]] && old_digest="${BASH_REMATCH[3]#*@}"

      repo="$ref"
      tag="latest"
      if [[ "${ref##*/}" == *:* ]]; then
        repo="${ref%:*}"
        tag="${ref##*:}"
      fi

      if [[ "$ref" == *'$'* ]]; then
        echo "$file: $ref contains an interpolation, skipped" >&2
        failed=1
        printf '%s\n' "$line" >>"$out"
        continue
      fi

      if ! tags="$(timeout 60 crane ls "$repo" 2>/dev/null)"; then
        echo "$file: listing the tags of $repo failed, only the digest is checked" >&2
        tags=""
      fi
      newest_minor="$(newest_tag "$tag" same-major <<<"$tags")"
      newest_major="$(newest_tag "$tag" any <<<"$tags")"
      target="$tag"
      if $check; then
        [[ "$newest_minor" == "$tag" ]] || echo "update   $repo: $tag -> $newest_minor"
      elif [[ "$newest_minor" != "$tag" ]]; then
        target="$newest_minor"
      fi
      if [[ "$newest_major" != "$newest_minor" ]]; then
        if $major && ! $check; then
          target="$newest_major"
        else
          echo "major    $repo: $tag -> $newest_major (--major)"
        fi
      fi
      if [[ "$target" != "$tag" ]]; then
        echo "tag      $repo: $tag -> $target"
        ref="$repo:$target"
        old_digest=""
      fi

      if ! digest="$(crane digest "$ref")"; then
        echo "$file: crane digest $ref failed" >&2
        failed=1
      elif [[ "$digest" == "$old_digest" ]]; then
        echo "ok       $ref"
      elif $check; then
        echo "outdated $ref (pinned ${old_digest:-nothing}, registry $digest)"
        failed=1
      else
        echo "pinned   $ref $digest"
        line="${prefix}${ref}@${digest}${suffix}"
        changed=true
      fi
    fi
    printf '%s\n' "$line" >>"$out"
  done <"$file"

  if $changed; then
    cat "$out" >"$file"
  fi
  rm -f "$out"
done < <(find "$dir" -name '*.nix' -type f -print0 | sort -z)

exit "$failed"
