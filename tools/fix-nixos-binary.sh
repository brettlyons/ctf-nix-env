#!/usr/bin/env bash
# Fix NixOS shared library/interpreter errors for CTF binaries
# Usage: ./fix-nixos-binary.sh <binary>

set -e

if [ $# -eq 0 ]; then
    echo "Usage: $0 <binary> [options]"
    echo ""
    echo "Options:"
    echo "  --check-only    Only check the binary, don't fix"
    echo "  --fhs           Run in FHS environment (last resort)"
    echo "  --gdb           Launch with gdb after fixing"
    echo ""
    echo "Examples:"
    echo "  $0 ./challenge              # Fix and run"
    echo "  $0 ./challenge --check-only # Check dependencies"
    echo "  $0 ./challenge --gdb        # Fix and debug with gdb"
    exit 1
fi

BINARY="$1"
CHECK_ONLY=false
USE_FHS=false
USE_GDB=false

# Parse options
shift
while [[ $# -gt 0 ]]; do
    case $1 in
        --check-only) CHECK_ONLY=true ;;
        --fhs) USE_FHS=true ;;
        --gdb) USE_GDB=true ;;
        *) echo "Unknown option: $1"; exit 1 ;;
    esac
    shift
done

if [ ! -f "$BINARY" ]; then
    echo "Error: Binary '$BINARY' not found"
    exit 1
fi

echo "🔍 Analyzing binary: $BINARY"
echo ""

# Check file type
echo "📄 File type:"
file "$BINARY"
echo ""

# Check current interpreter
echo "🔗 Current interpreter:"
readelf -l "$BINARY" 2>/dev/null | grep interpreter || echo "  (none - statically linked or not ELF)"
echo ""

# Check library dependencies
echo "📚 Library dependencies:"
if ldd "$BINARY" 2>&1 | grep -q "not found"; then
    echo "  ⚠️  Missing libraries detected:"
    ldd "$BINARY" 2>&1 | grep "not found"
    NEEDS_FIX=true
else
    ldd "$BINARY" 2>&1 || echo "  (none - statically linked)"
    NEEDS_FIX=false
fi
echo ""

if [ "$CHECK_ONLY" = true ]; then
    echo "✅ Check complete (--check-only mode)"
    exit 0
fi

# Fix interpreter if needed
if readelf -l "$BINARY" 2>/dev/null | grep -q interpreter; then
    CURRENT_INTERP=$(readelf -l "$BINARY" 2>/dev/null | grep interpreter | sed 's/.*\[//;s/\].*//')

    if [[ ! "$CURRENT_INTERP" =~ ^/nix/store ]]; then
        echo "🔧 Fixing interpreter for NixOS..."

        # Find correct NixOS interpreter
        if file "$BINARY" | grep -q "32-bit"; then
            NIXOS_INTERP=$(find /nix/store -name "ld-linux.so.2" 2>/dev/null | head -1)
        else
            NIXOS_INTERP=$(find /nix/store -name "ld-linux-x86-64.so.2" 2>/dev/null | head -1)
        fi

        if [ -z "$NIXOS_INTERP" ]; then
            echo "  ⚠️  Could not find NixOS interpreter"
            echo "  💡 Try: nix-shell -p glibc"
            USE_FHS=true
        else
            echo "  Setting interpreter to: $NIXOS_INTERP"

            # Create backup
            cp "$BINARY" "${BINARY}.bak"
            echo "  📦 Backup created: ${BINARY}.bak"

            # Patch interpreter
            patchelf --set-interpreter "$NIXOS_INTERP" "$BINARY"
            echo "  ✅ Interpreter patched"
        fi
        echo ""
    fi
fi

# If still have issues or --fhs requested, use FHS environment
if [ "$USE_FHS" = true ] || [ "$NEEDS_FIX" = true ]; then
    echo "🏗️  Using FHS (Filesystem Hierarchy Standard) environment..."
    echo ""
    echo "This creates a traditional /lib, /usr/lib structure for compatibility."
    echo ""

    if [ "$USE_GDB" = true ]; then
        echo "🐛 Launching with gdb in FHS environment..."
        nix-shell -p steam-run gdb --run "steam-run gdb $BINARY"
    else
        echo "▶️  Running in FHS environment..."
        nix-shell -p steam-run --run "steam-run $BINARY"
    fi
else
    # Test if binary works now
    echo "✅ Binary should now work on NixOS"
    echo ""

    if [ "$USE_GDB" = true ]; then
        echo "🐛 Launching with gdb..."
        echo ""
        echo "GDB Quick Reference:"
        echo "  r [args]        - run with arguments"
        echo "  b *0xADDRESS    - breakpoint at address"
        echo "  b function      - breakpoint at function"
        echo "  c               - continue"
        echo "  si / ni         - step/next instruction"
        echo "  x/10i \$rip      - examine next 10 instructions"
        echo "  info registers  - show all registers"
        echo "  disas           - disassemble current function"
        echo ""
        gdb "$BINARY"
    else
        echo "To run: ./$BINARY"
        echo "To debug: $0 $BINARY --gdb"
    fi
fi

echo ""
echo "💡 Tips:"
echo "  - Original binary backed up as ${BINARY}.bak"
echo "  - Use ltrace/strace to trace library/system calls"
echo "  - Use strings to extract readable strings"
echo "  - Check for crypto functions: strings $BINARY | grep -E '(md5|sha|hash)'"
