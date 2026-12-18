#!/usr/bin/env bash
# PreToolUse hook for Edit/Write: refuse hand edits to generated files.
# bin/codegen.sh and flutter gen-l10n write them through Bash, which this
# hook does not see, so codegen keeps working.
path="$(python3 -I -c 'import json,sys; print(json.load(sys.stdin).get("tool_input",{}).get("file_path",""))' 2>/dev/null)"
case "$path" in
  *.g.dart|*.freezed.dart|*/lib/core/l10n/generated/*|lib/core/l10n/generated/*)
    echo "Generated file: change its source and run bin/codegen.sh (strings: the .arb files and flutter gen-l10n)." >&2
    exit 2 ;;
esac
exit 0
