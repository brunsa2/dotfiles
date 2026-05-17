#!/usr/bin/env bash
# claude-statusline: chips-style status for Claude Code.
# Reads session JSON from stdin, emits one ANSI-colored line of pill-shaped
# chips (powerline half-circle caps + 24-bit backgrounds).
# Requires a Nerd Font terminal for the cap glyphs.

set -uo pipefail

input="$(cat)"

# ─── extract fields (one jq call) ────────────────────────────────────────────
IFS=$'\t' read -r model cwd cost_usd ctx_pct ctx_size rl5_pct rl5_reset rl7_pct rl7_reset < <(
  jq -r '[
    .model.display_name // "Claude",
    .workspace.current_dir // env.PWD,
    (.cost.total_cost_usd // 0 | tostring),
    (.context_window.used_percentage // 0 | tostring),
    (.context_window.context_window_size // 0 | tostring),
    (.rate_limits.five_hour.used_percentage // -1 | tostring),
    (.rate_limits.five_hour.resets_at // 0 | tostring),
    (.rate_limits.seven_day.used_percentage // -1 | tostring),
    (.rate_limits.seven_day.resets_at // 0 | tostring)
  ] | @tsv' <<< "$input"
)

# Strip trailing parenthetical: "Opus 4.7 (1M context)" → "Opus 4.7"
model="${model% (*}"

# ─── apartment palette (R;G;B triplets, used in 24-bit ANSI) ─────────────────
WOOD_1="20;16;10"       # #14100A — cost-chip alarm bg (rate-limit warning)
WOOD_2="32;24;14"       # #20180E — dark text on light chip
WOOD_4="92;61;34"       # #5C3D22 — context chip bg
CREAM_2="184;159;124"   # #B89F7C — time chip bg
CREAM_4="245;235;216"   # #F5EBD8 — text on dark chips
ORANGE_1="197;61;20"    # #C53D14 — cost chip bg
ORANGE_3="255;127;46"   # #FF7F2E — working/unstaged + ctx warn
BLUE_2="45;110;160"     # #2D6EA0 — model chip bg
WOOD_3="63;40;24"       # #3F2818 — path chip bg
SAGE_1="63;106;46"      # #3F6A2E — git chip bg
SAGE_4="168;212;144"    # #A8D490 — staged marker
RESET=$'\033[0m'

# ─── chip: ╭ content ╮ with colored bg + matching half-circle caps ───────────
LD=$''  # left half-circle (cap fg matches chip bg, no bg)
RD=$''  # right half-circle
chip() {
  local fg_text="$1" bg_chip="$2" content="$3"
  printf '\033[38;2;%sm%s\033[38;2;%s;48;2;%sm %s \033[0m\033[38;2;%sm%s%s' \
    "$bg_chip" "$LD" \
    "$fg_text" "$bg_chip" "$content" \
    "$bg_chip" "$RD" "$RESET"
}

# ─── short path: first letter of each parent, full basename ──────────────────
short_path() {
  local p="${1/#$HOME/~}"
  [[ "$p" == "/" || "$p" == "~" ]] && { printf '%s' "$p"; return; }
  awk -F/ 'BEGIN { OFS = "/" } {
    for (i = 1; i < NF; i++)
      if ($i != "" && $i != "~") $i = substr($i, 1, 1)
    print
  }' <<< "$p"
}

# ─── git chip: branch + ● (staged, sage) + ○ (working, orange) ───────────────
git_chip() {
  local dir="$1" branch
  cd "$dir" 2>/dev/null || return 1
  branch="$(git symbolic-ref --quiet --short HEAD 2>/dev/null)" \
    || branch="$(git rev-parse --short HEAD 2>/dev/null)" \
    || return 1
  [[ -z "$branch" ]] && return 1

  local porc dots=""
  porc="$(git status --porcelain 2>/dev/null)"
  if [[ -n "$porc" ]]; then
    # col 1 (staged): any non-space, non-? char → ●
    if grep -qE '^[^ ?]' <<< "$porc"; then
      dots+="$(printf ' \033[38;2;%sm●\033[38;2;%sm' "$SAGE_4" "$CREAM_4")"
    fi
    # col 2 (working): any non-space char, OR ?? (untracked) → ○
    if grep -qE '^.[^ ]|^\?\?' <<< "$porc"; then
      dots+="$(printf ' \033[38;2;%sm○\033[38;2;%sm' "$ORANGE_3" "$CREAM_4")"
    fi
  fi
  chip "$CREAM_4" "$SAGE_1" "${branch}${dots}"
}

# ─── context chip: "XX% of NM", text turns orange when ≥80% ─────────────────
fmt_size() {
  local n="$1"
  if   (( n >= 1000000 )); then printf '%dM' $(( n / 1000000 ))
  elif (( n >= 1000    )); then printf '%dk' $(( n / 1000 ))
  else                          printf '%d'  "$n"
  fi
}
ctx_chip() {
  local pct_int size_int
  pct_int="$(printf '%.0f' "$ctx_pct" 2>/dev/null || echo 0)"
  size_int="$(printf '%.0f' "$ctx_size" 2>/dev/null || echo 0)"
  local fg="$CREAM_4"
  (( pct_int >= 80 )) && fg="$ORANGE_3"
  local content="${pct_int}%"
  (( size_int > 0 )) && content+=" of $(fmt_size "$size_int")"
  chip "$fg" "$WOOD_4" "$content"
}

# ─── cost chip: "23%·2h / 12%·4d ($0.42)" — flips to alarm bg at ≥80% ───────
# fmt_until: compact countdown from now to a Unix epoch (e.g. "2h", "45m", "4d")
fmt_until() {
  local target="$1" now diff
  now="$(date +%s)"
  diff=$(( target - now ))
  (( diff <= 0    )) && { printf 'now'; return; }
  (( diff < 3600  )) && { printf '%dm' $(( diff / 60   )); return; }
  (( diff < 86400 )) && { printf '%dh' $(( diff / 3600 )); return; }
  printf '%dd' $(( diff / 86400 ))
}

cost_chip() {
  local cost_fmt rl5_int rl7_int content=""
  printf -v cost_fmt '$%.2f' "$cost_usd"
  rl5_int="$(printf '%.0f' "$rl5_pct" 2>/dev/null || echo -1)"
  rl7_int="$(printf '%.0f' "$rl7_pct" 2>/dev/null || echo -1)"

  if (( rl5_int >= 0 )); then
    content="${rl5_int}%·$(fmt_until "$rl5_reset")"
  fi
  if (( rl7_int >= 0 )); then
    [[ -n "$content" ]] && content+=" "
    content+="${rl7_int}%·$(fmt_until "$rl7_reset")"
  fi
  if [[ -n "$content" ]]; then
    content+=" (${cost_fmt})"
  else
    content="$cost_fmt"
  fi

  # Default: dark/calm (informational). Warning (≥80%): orange (alert).
  local fg="$CREAM_4" bg="$WOOD_1"
  if (( rl5_int >= 80 )) || (( rl7_int >= 80 )); then
    bg="$ORANGE_1"
  fi
  chip "$fg" "$bg" "$content"
}

# ─── assemble ────────────────────────────────────────────────────────────────
out="$(chip "$CREAM_4" "$BLUE_2"   "$model")"
out+=" $(chip "$CREAM_4" "$WOOD_3" "$(short_path "$cwd")")"
gc="$(git_chip "$cwd")" && out+=" $gc"
out+=" $(ctx_chip)"
out+=" $(cost_chip)"
out+=" $(chip "$WOOD_2"  "$CREAM_2"  "$(date +%H:%M)")"

printf '%s\n' "$out"
