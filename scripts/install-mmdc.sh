#!/usr/bin/env bash
# Install @mermaid-js/mermaid-cli into a local prefix via pnpm and download
# chrome-headless-shell before exposing the mmdc wrapper.
set -euo pipefail

INSTALL_DIR="${MMDC_INSTALL_DIR:-${XDG_DATA_HOME:-$HOME/.local/share}/nvim/mmdc}"
MISE_SHIMS="${MISE_SHIMS:-$HOME/.local/share/mise/shims}"
WRAPPER_DIR="${MMDC_WRAPPER_DIR:-$HOME/.local/bin}"

export PATH="$HOME/.local/bin:$MISE_SHIMS:$PATH"

for tool in node pnpm; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "Error: $tool is required" >&2
    exit 1
  fi
done

stage=""
wrapper_tmp=""
cleanup() {
  [ -n "$stage" ] && rm -rf "$stage"
  [ -n "$wrapper_tmp" ] && rm -f "$wrapper_tmp"
}
trap cleanup EXIT

write_wrapper() {
  mkdir -p "$WRAPPER_DIR"
  wrapper_tmp=$(mktemp "$WRAPPER_DIR/.mmdc.XXXXXX")
  printf '#!/usr/bin/env bash\nexec %q "$@"\n' "$INSTALL_DIR/node_modules/.bin/mmdc" >"$wrapper_tmp"
  chmod +x "$wrapper_tmp"
  mv -f "$wrapper_tmp" "$WRAPPER_DIR/mmdc"
  wrapper_tmp=""
}

mkdir -p "$(dirname "$INSTALL_DIR")"
stage=$(mktemp -d "$(dirname "$INSTALL_DIR")/.mmdc.XXXXXX")

printf '{"private":true}\n' >"$stage/package.json"
pnpm --dir "$stage" --ignore-scripts add @mermaid-js/mermaid-cli

if [ ! -x "$stage/node_modules/.bin/mmdc" ]; then
  echo "Error: mmdc binary not found under $stage" >&2
  exit 1
fi

if [ -x "$stage/node_modules/.bin/puppeteer" ]; then
  (cd "$stage" && "$stage/node_modules/.bin/puppeteer" browsers install chrome-headless-shell)
else
  puppeteer_cli=""
  while IFS= read -r path; do
    puppeteer_cli="$path"
    break
  done < <(find "$stage/node_modules" -path '*/puppeteer/lib/puppeteer/node/cli.js' -print)

  if [ -z "$puppeteer_cli" ]; then
    echo "Error: puppeteer CLI not found under $stage" >&2
    exit 1
  fi
  (cd "$stage" && node "$puppeteer_cli" browsers install chrome-headless-shell)
fi

rm -rf "$INSTALL_DIR"
mv "$stage" "$INSTALL_DIR"
stage=""
write_wrapper
