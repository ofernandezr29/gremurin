#!/bin/sh
# (re)start the shell inside the nested preview, log to $RUN/qs.log.
# Only touches qs processes that belong to the nested session.
R=${XDG_RUNTIME_DIR}/gremurin-preview
"$(dirname "$0")/preview-nested.sh" killqs
sleep 0.3
"$(dirname "$0")/preview-nested.sh" run "sh -c 'qs -c gremurin > $R/qs.log 2>&1'"
sleep "${1:-3}"
grep -E "ERROR|WARN|caused" "$R/qs.log" | head -20
