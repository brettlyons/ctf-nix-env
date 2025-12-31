#!/usr/bin/env bash
# Test OCR-flags script
# Usage: ./test-ocr.sh

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
OCR_SCRIPT="$SCRIPT_DIR/ocr-flags.sh"
TEST_IMAGE="$SCRIPT_DIR/reassembled_proper.jpg"

echo "🧪 Testing OCR-Flags Script"
echo "==========================="
echo ""

# Check if test image exists
if [ ! -f "$TEST_IMAGE" ]; then
    echo "❌ Test image not found: $TEST_IMAGE"
    exit 1
fi

echo "📸 Test image: reassembled_proper.jpg"
echo "🎯 Expected flag: SKY-SCBL-3091"
echo ""

# Run the OCR script
echo "Running ocr-flags.sh..."
echo ""

OUTPUT=$("$OCR_SCRIPT" "$TEST_IMAGE" 2>&1)

echo "$OUTPUT"
echo ""

# Check if flag was found
if echo "$OUTPUT" | grep -q "SKY-SCBL-3091"; then
    echo "✅ TEST PASSED: Flag SKY-SCBL-3091 found!"
    exit 0
else
    echo "❌ TEST FAILED: Expected flag not found"
    echo ""
    echo "Trying with --all to see full output:"
    "$OCR_SCRIPT" "$TEST_IMAGE" --all
    exit 1
fi
