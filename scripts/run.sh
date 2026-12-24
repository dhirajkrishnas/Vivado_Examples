#!/usr/bin/env bash
# Linux entry point. Finds Vivado, then hands over to run.tcl.
# Without Vivado it falls back to tclsh and Icarus Verilog (simulation only).
root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if [ -z "$VIVADO_DIR" ]; then
  if command -v vivado >/dev/null; then
    VIVADO_DIR="$(dirname "$(dirname "$(readlink -f "$(command -v vivado)")")")"
  else
    VIVADO_DIR="$(ls -d /opt/Xilinx/20*/Vivado /tools/Xilinx/20*/Vivado \
      /opt/Xilinx/Vivado/20* /tools/Xilinx/Vivado/20* 2>/dev/null | sort | tail -n 1)"
  fi
fi
export VIVADO_DIR

if [ -n "$VIVADO_DIR" ]; then
  exec "$VIVADO_DIR/bin/xtclsh" "$root/scripts/run.tcl" "$@"
elif command -v tclsh >/dev/null; then
  exec tclsh "$root/scripts/run.tcl" "$@"
fi
echo "Could not find Vivado. Install it (docs/setup.md), or tell me where it is:"
echo "    export VIVADO_DIR=/path/to/2025.2/Vivado"
exit 1
