#!/bin/bash

# Check if USDT probes exist in an executable
# Works on both macOS and Linux

if [ $# -eq 0 ]; then
    echo "Usage: $0 <executable>"
    echo ""
    echo "Check if USDT probes are embedded in an executable"
    echo ""
    echo "Examples:"
    echo "  $0 ./example.exe"
    echo "  $0 _build/default/examples/simple/example.exe"
    exit 1
fi

EXECUTABLE="$1"

if [ ! -f "$EXECUTABLE" ]; then
    echo "Error: File not found: $EXECUTABLE"
    exit 1
fi

echo "Checking USDT probes in: $EXECUTABLE"
echo ""

# Detect OS
if [[ "$OSTYPE" == "darwin"* ]]; then
    # macOS - use otool to check for LC_NOTE section
    echo "Platform: macOS (using otool)"
    echo "----------------------------------------"

    if otool -l "$EXECUTABLE" 2>/dev/null | grep -q "LC_NOTE"; then
        echo "✓ USDT probes found (LC_NOTE section present)"
        echo ""
        echo "Probe details:"
        otool -l "$EXECUTABLE" | grep -A10 "LC_NOTE"
    else
        echo "✗ No USDT probes found"
        echo "  (No LC_NOTE section in Mach-O binary)"
    fi

    echo ""
    echo "To list probes with DTrace:"
    echo "  sudo dtrace -l -n 'ocaml_app*:::*' -c $EXECUTABLE"

elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
    # Linux - use readelf to check for .note.stapsdt section
    echo "Platform: Linux (using readelf)"
    echo "----------------------------------------"

    if readelf -n "$EXECUTABLE" 2>/dev/null | grep -q "stapsdt"; then
        echo "✓ USDT probes found (.note.stapsdt section present)"
        echo ""
        echo "Probe details:"
        readelf -n "$EXECUTABLE" | grep -A3 "stapsdt"
    else
        echo "✗ No USDT probes found"
        echo "  (No .note.stapsdt section in ELF binary)"
    fi

    echo ""
    echo "To list probes with bpftrace:"
    echo "  sudo bpftrace -l 'usdt:$EXECUTABLE:*'"
    echo ""
    echo "To trace probes:"
    echo "  sudo bpftrace -e 'usdt:$EXECUTABLE:ocaml_app:* { printf(\"%s\\n\", probe); }' -c $EXECUTABLE"

else
    echo "Platform: Unknown ($OSTYPE)"
    echo "----------------------------------------"
    echo "This script supports macOS and Linux only"
    exit 1
fi

echo ""
