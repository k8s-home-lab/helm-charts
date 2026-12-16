#!/usr/bin/env bash
set -euo pipefail

package_dir="${1%/}"
update_type="$2"
image="$3"
version="$4"

repo=$(git rev-parse --show-toplevel)
rel_chart="${package_dir}/Chart.yaml"
chart="${repo}/${rel_chart}"

orig_version=$(git show "origin/master:${rel_chart}" 2>/dev/null | awk '/^version:/ {print $2; exit}')
version=$(awk '/^version:/ {print $2; exit}' "$chart")
[[ -n "$version" ]] || { echo "No valid version found" >&2; exit 1; }

IFS='.' read -r orig_major orig_minor orig_patch <<< "${orig_version:-0.0.0}"

if [[ "$update_type" =~ ^(major|replacement)$ ]]; then
  next_minor=$(( orig_minor + 1 ))
  next_patch=0
else
  next_minor="$orig_minor"
  next_patch=$(( orig_patch + 1 ))
fi
next_version="${orig_major}.${next_minor}.${next_patch}"

# Only bump if next_version is higher than both current and original versions
is_higher() {
  local a="$1" b="$2"
  [[ "$(printf '%s\n%s\n' "$a" "$b" | sort -V | tail -n1)" == "$a" && "$a" != "$b" ]]
}

if is_higher "$next_version" "$version" || is_higher "$next_version" "$orig_version"; then
  sed -i "s/^version:.*/version: ${next_version}/" "$chart"
fi

# desc="Applied ${update_type} update of image ${docker_image} to ${docker_version}"
desc="Upgraded \`${image}\` chart dependency to version \`${version}\`."

if git diff --quiet "origin/master" -- "$chart" 2>/dev/null; then
  # First change from origin/master: replace existing artifacthub.io/changes entries
  sed -i '/artifacthub\.io\/changes:/,$d' "$chart"
  cat >> "$chart" <<EOF
    artifacthub.io/changes: |
      - kind: changed
        description: ${desc}
EOF
else
  # Already changed: append another entry
  cat >> "$chart" <<EOF
      - kind: changed
        description: ${desc}
EOF
fi
