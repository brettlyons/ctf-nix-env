#!/usr/bin/env bash
# OCR image files and extract flag patterns
# Usage: ./ocr-flags.sh <image_file> [flag_pattern]

set -e

if [ $# -eq 0 ]; then
    echo "Usage: $0 <image_file> [flag_pattern]"
    echo ""
    echo "Examples:"
    echo "  $0 challenge.png                    # Default: SKY-[A-Z]+-[0-9]+"
    echo "  $0 challenge.jpg 'FLAG{.*}'         # Custom pattern"
    echo "  $0 challenge.png --all              # Show all OCR output"
    echo ""
    echo "Supported formats: PNG, JPG, JPEG, BMP, TIFF, GIF"
    echo "OCR engines: Tries EasyOCR first (better accuracy), falls back to Tesseract"
    exit 1
fi

IMAGE="$1"
FLAG_PATTERN="${2:-SKY-[A-Z]+-[0-9]+}"
SHOW_ALL=false

if [ "$2" = "--all" ]; then
    SHOW_ALL=true
fi

if [ ! -f "$IMAGE" ]; then
    echo "Error: Image file '$IMAGE' not found"
    exit 1
fi

echo "🔍 OCR Analysis: $IMAGE"
echo ""

# Create temp file for OCR output
TEMP_OUTPUT=$(mktemp)
trap "rm -f $TEMP_OUTPUT" EXIT

# Try ocrs first (Rust-based, fast and accurate)
if command -v ocrs &> /dev/null; then
    echo "📝 Running ocrs (Rust-based, primary)..."
    ocrs "$IMAGE" 2>/dev/null > "$TEMP_OUTPUT" || true

    if [ -s "$TEMP_OUTPUT" ]; then
        echo "   ✓ ocrs extracted text"
    else
        echo "   ⚠️  ocrs failed, trying Tesseract..."
    fi
fi

# Fallback to Tesseract if ocrs failed or not available
if [ ! -s "$TEMP_OUTPUT" ]; then
    if ! command -v tesseract &> /dev/null; then
        echo "Error: No OCR engines available"
        echo "Run: nix develop (in flake.nix directory)"
        exit 1
    fi

    echo "📝 Running Tesseract (fallback)..."
    tesseract "$IMAGE" stdout 2>/dev/null > "$TEMP_OUTPUT" || true

    if [ ! -s "$TEMP_OUTPUT" ]; then
        echo "⚠️  No text extracted from image"
        exit 1
    fi
fi

echo "✅ OCR complete"
echo ""

# Show all output if requested
if [ "$SHOW_ALL" = true ]; then
    echo "📄 Full OCR Output:"
    echo "===================="
    cat "$TEMP_OUTPUT"
    echo "===================="
    echo ""
fi

# Search for flag pattern
echo "🎯 Searching for flags (pattern: $FLAG_PATTERN)..."
echo ""

FLAGS=$(grep -Eo "$FLAG_PATTERN" "$TEMP_OUTPUT" || true)

if [ -n "$FLAGS" ]; then
    echo "🚩 FLAGS FOUND:"
    echo "$FLAGS" | sort -u
    echo ""

    # Count unique flags
    FLAG_COUNT=$(echo "$FLAGS" | sort -u | wc -l)
    echo "Found $FLAG_COUNT unique flag(s)"
else
    echo "❌ No flags matching pattern found"
    echo ""
    echo "💡 Try:"
    echo "  - View all output: $0 $IMAGE --all"
    echo "  - Custom pattern: $0 $IMAGE 'your-pattern'"
    echo "  - Common patterns:"
    echo "      FLAG{.*}                  # FLAG{...}"
    echo "      [A-Z]{3}-[A-Z]+-[0-9]+   # XXX-XXXX-####"
    echo "      CTF{[^}]+}                # CTF{...}"
fi

echo ""
echo "💾 Full OCR output saved to: $TEMP_OUTPUT"
echo "   (will be deleted on exit)"
