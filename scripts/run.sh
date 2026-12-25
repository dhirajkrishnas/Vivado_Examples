#!/usr/bin/env bash
# Linux entry point. Finds Vivado, then hands over to run.tcl.
# Without Vivado it falls back to tclsh and Icarus Verilog (simulation only).
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# Prints the newest of the given folders that really contains Vivado.
newest() {
  for dir in "$@"; do
    if [ -e "$dir/bin/xtclsh" ]; then
      echo "$(echo "$dir" | grep -oE '20[0-9][0-9]\.[0-9.]*[0-9]' | tail -n 1)|$dir"
    fi
  done | sort -V | tail -n 1 | cut -d '|' -f 2-
}

if [ -z "$VIVADO_DIR" ]; then
  if command -v vivado >/dev/null; then
    VIVADO_DIR="$(dirname "$(dirname "$(readlink -f "$(command -v vivado)")")")"
  else
    # The version of this course first, then any other.
    VIVADO_DIR="$(newest {/opt,/tools}/{Xilinx,AMDDesignTools}/{2025.2*/Vivado,Vivado/2025.2*})"
    if [ -z "$VIVADO_DIR" ]; then
      VIVADO_DIR="$(newest {/opt,/tools}/{Xilinx,AMDDesignTools}/{20*/Vivado,Vivado/20*})"
    fi
  fi
elif [ ! -e "$VIVADO_DIR/bin/xtclsh" ]; then
  echo "VIVADO_DIR is \"$VIVADO_DIR\", but there is no bin/xtclsh in it."
  exit 1
fi
export VIVADO_DIR

if [ -n "$VIVADO_DIR" ]; then
  case "$VIVADO_DIR" in
    *2025.2*) ;;
    *) echo "Note: using $VIVADO_DIR. This course is tested with Vivado 2025.2." >&2 ;;
  esac
  exec "$VIVADO_DIR/bin/xtclsh" "$root/scripts/run.tcl" "$@"
elif command -v tclsh >/dev/null; then
  exec tclsh "$root/scripts/run.tcl" "$@"
fi
echo "Could not find Vivado. Install it (docs/setup.md), or tell me where it is:"
echo "    export VIVADO_DIR=/path/to/2025.2/Vivado"
exit 1
