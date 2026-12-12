#!/usr/bin/env bash
# PostToolUse hook: when a search asks a Go symbol question, name the gosym call that answers it.
# Wired on the search tools (Claude Code: Grep, and Bash for a grep or rg command; Cursor: Grep and
# Shell). Claude Code reads hookSpecificOutput.additionalContext, Cursor additional_context.
#
# A symbol question is a search for a declaration (`func Name`, `func (r *T) Name`, `type Name`) or
# for one identifier (`Name`, `Name\(`, `x\.Name`), inside a Go module, not limited to non-Go files.
# The search itself has already run: the hook adds one line beside its result, so the next lookup
# goes to gopls, which resolves by type and leaves out comments and same-name hits. It never blocks,
# says nothing about a text search, and always exits 0.
#
# Cost: no command is run on the way to a "no" (bash builtins only), and one or two on the way to a
# hint. A session gets one hint per name and at most three per agent, subagents counted apart.
set -u
payload=""
[ -t 0 ] || payload="$(cat)"
[ -n "$payload" ] || exit 0
# Cutting out the request below takes seconds when a long answer comes before it: a large payload
# without the request near its start goes without a hint.
[ "${#payload}" -le 32768 ] || case "${payload:0:4096}" in *'"tool_input"'*) ;; *) exit 0 ;; esac

# field NAME [TEXT]: REPLY is the first JSON string value of that key in TEXT (default: the whole
# payload), still JSON-escaped; "" without one. The value pattern takes an escaped character or an
# ordinary one, so an embedded \" does not end it.
field() {
  local re="\"$1\"[[:space:]]*:[[:space:]]*\"(([^\"\\\\]|\\\\.)*)\"" text="${2-$payload}"
  REPLY=""
  if [[ $text =~ $re ]]; then REPLY="${BASH_REMATCH[1]}"; fi
}
# What the tool was asked, without what it answered: a result carries keys of its own (a path, a
# type), and only the request's may decide. Claude Code names the answer tool_response, Cursor
# tool_output.
input="${payload#*\"tool_input\"}"
input="${input%%\"tool_response\"*}"; input="${input%%\"tool_output\"*}"
# unescape TEXT: REPLY is the JSON string's text (\\ and \" undone, \n and \t as spaces).
unescape() {
  local s="$1" bs='\' q='"' keep=$'\001'
  s="${s//"$bs$bs"/$keep}"; s="${s//"$bs$q"/$q}"; s="${s//"${bs}n"/ }"; s="${s//"${bs}t"/ }"
  REPLY="${s//$keep/$bs}"
}

field tool_name; tool="$REPLY"
pat=""; where=""; start=""
case "$tool" in
  Grep)
    field pattern "$input"; unescape "$REPLY"; pat="$REPLY"
    field glob "$input"; glob="$REPLY"; field type "$input"; kind="$REPLY"; field path "$input"; unescape "$REPLY"; start="$REPLY"
    case "$glob" in ""|*go*) ;; *) exit 0 ;; esac          # a glob that leaves Go files out
    case "$kind" in ""|go) ;; *) exit 0 ;; esac
    where="$start" ;;
  Bash|Shell)
    field command "$input"; unescape "$REPLY"; cmd="$REPLY"
    re='(^|[;&|[:space:]])(grep|egrep|fgrep|rg)[[:space:]]+(.*)$'
    [[ $cmd =~ $re ]] || exit 0
    rest="${BASH_REMATCH[3]}"; where="$rest"
    # A grep behind a pipe filters another command's output (a log, ps, git log): a text search.
    pre="${cmd%"${BASH_REMATCH[0]}"}${BASH_REMATCH[1]}"; pre="${pre%"${pre##*[![:space:]]}"}"
    case "$pre" in *'||') ;; *'|') exit 0 ;; esac
    # rg -t or --type names the file type searched: any other than Go is a text search.
    case " $rest" in *' -t '[!g]*|*' -t'[!g' ']*|*' --type '[!g]*|*' --type='[!g]*) exit 0 ;; esac
    # The pattern is the first word that is not an option or an option's value; -e names it outright.
    while :; do
      rest="${rest#"${rest%%[![:space:]]*}"}"
      case "$rest" in
        "") exit 0 ;;
        -e\ *|--regexp\ *) rest="${rest#* }" ;;
        -[ABCmgtjf]\ *|--glob\ *|--type\ *|--include\ *|--exclude\ *|--exclude-dir\ *|--max-count\ *|--context\ *)
          rest="${rest#* }"; rest="${rest#"${rest%%[![:space:]]*}"}"
          case "$rest" in *\ *) rest="${rest#* }" ;; *) exit 0 ;; esac ;;
        -*) case "$rest" in *\ *) rest="${rest#* }" ;; *) exit 0 ;; esac ;;
        \'*) rest="${rest#\'}"; pat="${rest%%\'*}"; break ;;
        \"*) rest="${rest#\"}"; pat="${rest%%\"*}"; break ;;
        *) pat="${rest%%[[:space:];&|]*}"; break ;;
      esac
    done
    # The first absolute path the command names says which checkout it searches.
    re='(^|[[:space:]="'\''])(/[^[:space:];&|"'\'']+)'
    if [[ $cmd =~ $re ]]; then start="${BASH_REMATCH[2]}"; fi ;;
  *) exit 0 ;;
esac
[ -n "$pat" ] || exit 0
# A search limited to documents, SQL or configuration is a text search, whatever its pattern.
case "$where" in
  *.go*) ;;
  *.md*|*.sql*|*.yml*|*.yaml*|*.json*|*.toml*|*.txt*|docs|docs/*|*/docs/*|*/docs|*\ docs*) exit 0 ;;
esac

# What the pattern asks. Regex class escapes become spaces and the other backslashes go; what is
# left may hold identifiers, spaces and regex punctuation only. Anything else (a quote, a slash, a
# colon, a format verb) makes it a text search.
decl=0; iface=0; recv=0
re='(^|[^[:alnum:]_])(func|type)([^[:alnum:]_]|$)'
if [[ $pat =~ $re ]]; then decl=1; fi
case "$pat" in *interface*) iface=1 ;; esac
p="$pat"
for esc in b B s S w W d D '<' '>'; do p="${p//"\\$esc"/ }"; done
p="${p//"[[:space:]]"/ }"; p="${p//\\/}"
re='func[^[:alnum:]_]*\('
if [[ $p =~ $re ]]; then recv=1; fi
residue="${p//[A-Za-z0-9_[:space:]]/}"
punct='[][^.*+?()|{},$]'                    # held in a variable: a } in the expansion would end it
residue="${residue//$punct/}"
[ -z "$residue" ] || exit 0
call=0; case "$p" in *[A-Za-z0-9_]\(*) call=1 ;; esac
sel=0;  case "$p" in *[A-Za-z0-9_].[A-Za-z_]*) sel=1 ;; esac
alt=0;  case "$p" in *\|*) alt=1 ;; esac

set -f
# shellcheck disable=SC2086  # word splitting is the point: one word per identifier
set -- ${p//[^A-Za-z0-9_]/ }
set +f
words=""; n=0
for w in "$@"; do
  case "$w" in func|type|interface|struct|var|const|package|[0-9]*) continue ;; esac
  n=$((n + 1)); words="$words $w"
done
# shellcheck disable=SC2086
set -- $words
name=""; ask=""
if [ "$decl" -eq 1 ]; then
  # A receiver with no method after it lists a type's methods, which no one declaration answers.
  [ "$recv" -eq 0 ] || case "$p" in *\)*[A-Za-z_]*) ;; *) exit 0 ;; esac
  case "$n:$recv" in
    1:*) name="$1" ;;
    2:1) name="$2" ;;                       # a receiver with its type or its variable left open
    3:1) name="$2.$3" ;;                    # func (r *Type) Method
    *) exit 0 ;;
  esac
  case "$name" in Test|Benchmark|Fuzz|Example) exit 0 ;; esac   # a listing of tests
  ask=def
else
  case "$n:$sel:$alt" in
    1:*) name="$1" ;;
    2:1:0) name="$2"                        # x.Name: the selector's right-hand side, unless x is
      # a standard package or a test's t, where gosym answers with the module's namesakes or nothing
      case "$1" in fmt|errors|context|time|strings|strconv|bytes|io|os|http|json|sort|slices|maps|sync|atomic|filepath|log|slog|t|b|tb) exit 0 ;; esac ;;
    [23]:0:1) name="$1" ;;                  # A|B: one call per name
    *) exit 0 ;;
  esac
  # A lone lower-case or upper-case word is as likely prose or a constant in a log line.
  case "$name" in *[A-Z]*) ;; *) [ $((call + sel)) -gt 0 ] || exit 0 ;; esac
  case "$name" in *[a-z]*) ;; *) exit 0 ;; esac
  ask=refs
fi
[ "${#name}" -ge 3 ] || exit 0

# The module being searched: the nearest go.work or go.mod above the search's own path, else above
# the folder the tool ran in. Outside a Go module the hook stays silent.
field cwd; unescape "$REPLY"; cwd="$REPLY"
cursor=0
if [ -n "${CURSOR_PLUGIN_ROOT:-}" ]; then cursor=1; else case "$payload" in *'"cursor_version"'*) cursor=1 ;; esac; fi
[ -n "$cwd" ] || { if [ "$cursor" -eq 1 ]; then cwd="${CURSOR_PROJECT_DIR:-}"; else cwd="$PWD"; fi; }
case "$start" in
  /*) ;;
  "") start="$cwd" ;;
  *) start="${cwd%/}/$start" ;;
esac
[ -e "$start" ] || start="$cwd"
[ -d "$start" ] || start="${start%/*}"
root=""; d="${start%/}"
while [ -n "$d" ]; do
  if [ -f "$d/go.work" ] || [ -f "$d/go.mod" ]; then root="$d"; break; fi
  d="${d%/*}"
done
[ -n "$root" ] || exit 0

# One hint per name, and three per agent, in a session. Cursor names the session conversation_id.
field session_id; sid="$REPLY"
[ -n "$sid" ] || { field conversation_id; sid="$REPLY"; }
field agent_id; sid="${sid:-ppid$PPID}.${REPLY:-main}"   # each agent, the main one too, counts its own
sid="${sid//[^A-Za-z0-9_.-]/}"
marks="${TMPDIR:-/tmp}"; marks="${marks%/}/go-coding-symnudge.$sid"
set -- "$marks".*
[ -e "$1" ] || set --
[ $# -lt 3 ] || exit 0
# The marker is made only where none exists, so of two searches at once only one hints. The braces
# apply 2>/dev/null to the redirection too: an unwritable TMPDIR prints nothing and still hints.
set -C
{ : > "$marks.$name"; } 2>/dev/null || [ ! -e "$marks.$name" ] || exit 0
set +C

# Claude Code puts the plugin's bin/ on the Bash tool's PATH, so gosym is a bare command there;
# Cursor has no such folder, so its hint names the helper in this install.
if [ "$cursor" -eq 1 ]; then
  gosym="$(cd "$(dirname "$0")/.." 2>/dev/null && pwd)/skills/go-coding/scripts/gosym"
else
  gosym="gosym"
fi
case "$root" in *[!A-Za-z0-9_./-]*) dir="'$root'" ;; *) dir="$root" ;; esac
if [ "$ask" = def ]; then
  what="where ${name} is declared"
  also="refs, impl and callers take the same name"
  [ "$iface" -eq 0 ] || also="impl ${name} lists the types that satisfy it"
else
  what="uses of the Go symbol ${name}"
  also="callers for the calls only, impl for an interface"
  [ "$call" -eq 0 ] || { ask=callers; also="refs for every use"; }
  case "$name" in *.*) ;; *) also="$also; Type.${name} or a path part narrows it" ;; esac
fi
msg="› go-coding: for ${what}, ask gopls, which resolves by type and skips comments and same-name hits: ${gosym} -C ${dir} ${ask} ${name} (${also}). grep is for text."
# The module path and, on Cursor, the install path are built from outside text: escape them for JSON.
msg="${msg//\\/\\\\}"; msg="${msg//\"/\\\"}"
if [ "$cursor" -eq 1 ]; then
  printf '{"additional_context":"%s"}\n' "$msg"
elif [ -n "${CLAUDE_PLUGIN_ROOT:-}" ] || case "$payload" in *'"hook_event_name"'*) true ;; *) false ;; esac; then
  printf '{"hookSpecificOutput":{"hookEventName":"PostToolUse","additionalContext":"%s"}}\n' "$msg"
else
  printf '%s\n' "$msg"                           # a manual run: plain line
fi
exit 0
