#!/usr/bin/env bash
# annuler.sh — replay the undo journal (etat/<NOM>/annuler.list) bottom-up.
# Usage: ./annuler.sh conf/<name>.conf [step]   e.g. step = 04_nettoyage ; no step = everything
#        a boot restore (EDL) is listed last and asks for OUI.
. "$(dirname "$0")/lib/commun.sh"
ONLY="${EXTRA_ARGS[0]:-}"
[ -s "$UNDO" ] || die "nothing to undo ($UNDO)"
need_device
tac "$UNDO" | while IFS=$'\t' read -r step kind cmd; do
  [ -n "$ONLY" ] && [ "$step" != "$ONLY" ] && continue
  case "$kind" in
    SH)   adbs "$cmd" </dev/null;;
    HOST) if [[ "$cmd" == EDL* ]]; then
            img="${cmd##* }"; q_="Restore original boot $img via EDL (device must be in EDL)?"
            if [ "$DRY_RUN" = 1 ]; then confirm "$q_"; else confirm "$q_" </dev/tty || continue; fi
            run "$EDL_BIN" w boot "$img" ${EDL_LOADER:+--loader="$EDL_LOADER"}; run "$EDL_BIN" reset ${EDL_LOADER:+--loader="$EDL_LOADER"}
          else [ -n "$SERIAL" ] && cmd="${cmd/#adb /adb -s $SERIAL }"; run bash -c "$cmd" </dev/null; fi;;
  esac
done
[ "$DRY_RUN" = 1 ] && exit 0
cp "$UNDO" "$UNDO.bak-$(date +%F_%H%M%S)"
if [ -n "$ONLY" ]; then awk -F'\t' -v s="$ONLY" '$1!=s' "$UNDO" > "$UNDO.tmp"; mv "$UNDO.tmp" "$UNDO"
else : > "$UNDO"; fi
log "undo done; reboot the device to unload Magisk modules"
exit 0
