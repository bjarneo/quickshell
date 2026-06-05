#!/usr/bin/env bash
set -euo pipefail

if ! command -v cliphist >/dev/null 2>&1 || ! command -v jq >/dev/null 2>&1; then
  printf '[]\n'
  exit 0
fi

cache_dir="${XDG_CACHE_HOME:-$HOME/.cache}/quickshell/omni-clipboard"
mkdir -p "$cache_dir"

tmp="$(mktemp)"
list_tmp="$(mktemp)"
trap 'rm -f "$tmp" "$list_tmp"' EXIT

cliphist list > "$list_tmp" 2>/dev/null || true

head -80 "$list_tmp" | while IFS= read -r line; do
  [ -n "$line" ] || continue

  id="$(printf '%s\n' "$line" | awk '{print $1}')"
  body="${line#*$'\t'}"
  if [ "$body" = "$line" ]; then
    body="$(printf '%s\n' "$line" | sed -E 's/^[0-9]+[[:space:]]+//')"
  fi

  title="$(printf '%s' "$body" | tr '\n\t' '  ' | sed -E 's/[[:space:]]+/ /g; s/^ //; s/ $//')"
  [ -n "$title" ] || title="(empty clipboard item)"

  kind="text"
  display_category="Clipboard"
  icon="󰅎"
  preview_path=""
  preview_meta=""
  keywords="$title clipboard history paste copy"

  if printf '%s\n' "$body" | grep -qiE '^\[\[ binary data .* (png|jpg|jpeg|webp|gif|bmp|ico|avif) [0-9]+x[0-9]+ \]\]$'; then
    meta="$(printf '%s\n' "$body" | sed -nE 's/^\[\[ binary data (.*) (png|jpg|jpeg|webp|gif|bmp|ico|avif) ([0-9]+x[0-9]+) \]\]$/\1\t\2\t\3/p')"
    size="$(printf '%s' "$meta" | cut -f1)"
    ext="$(printf '%s' "$meta" | cut -f2 | tr '[:upper:]' '[:lower:]')"
    dims="$(printf '%s' "$meta" | cut -f3)"
    upper_ext="$(printf '%s' "$ext" | tr '[:lower:]' '[:upper:]')"
    kind="image"
    display_category="$upper_ext"
    icon="󰋩"
    title="Image ${dims}"
    preview_meta="${upper_ext}  ·  ${dims}  ·  ${size}"
    keywords="image ${ext} ${dims} ${size} clipboard history paste copy"
    preview_path="${cache_dir}/${id}.${ext}"
    if [ ! -s "$preview_path" ]; then
      if printf '%s\n' "$line" | cliphist decode > "${preview_path}.tmp" 2>/dev/null; then
        mv "${preview_path}.tmp" "$preview_path"
      else
        rm -f "${preview_path}.tmp"
        preview_path=""
      fi
    fi
  elif [ "${#title}" -gt 78 ]; then
    title="${title:0:75}..."
  fi

  jq -cn \
    --arg title "$title" \
    --arg icon "$icon" \
    --arg displayCategory "$display_category" \
    --arg keywords "$keywords" \
    --arg raw "$line" \
    --arg kind "$kind" \
    --arg previewPath "$preview_path" \
    --arg previewMeta "$preview_meta" \
    '{
      title: $title,
      icon: $icon,
      category: "Clipboard",
      displayCategory: $displayCategory,
      keywords: $keywords,
      isClipboard: true,
      raw: $raw,
      clipboardKind: $kind,
      previewPath: $previewPath,
      previewMeta: $previewMeta,
      exec: "cliphist decode | wl-copy",
      _t: ($title | ascii_downcase),
      _k: ($keywords | ascii_downcase),
      _c: "clipboard"
    }' >> "$tmp"
done

jq -s . "$tmp"
