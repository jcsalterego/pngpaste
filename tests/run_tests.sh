#!/bin/bash

# Main test runner for pngpaste

set -e

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$TESTS_DIR")"

echo "========================================"
echo "pngpaste Test Suite"
echo "========================================"
echo ""

# Build the project first
echo "Building pngpaste..."
make -C "$PROJECT_DIR" all

if [ ! -f "$PROJECT_DIR/pngpaste" ]; then
    echo "ERROR: Build failed, pngpaste binary not found"
    exit 1
fi

echo "Build successful!"
echo ""

# Show version
"$PROJECT_DIR/pngpaste" -v
echo ""

# Check for test fixtures
if [ ! -f "$TESTS_DIR/fixtures/sample.png" ]; then
    echo "WARNING: Test fixture sample.png not found"
    echo "Creating test fixture..."
    python3 -c "
import struct
import zlib

def create_png(width, height, color):
    def make_chunk(chunk_type, data):
        chunk = chunk_type + data
        return struct.pack('>I', len(data)) + chunk + struct.pack('>I', zlib.crc32(chunk) & 0xffffffff)

    header = b'\x89PNG\r\n\x1a\n'
    ihdr = make_chunk(b'IHDR', struct.pack('>IIBBBBB', width, height, 8, 2, 0, 0, 0))
    raw_data = b''.join(b'\x00' + bytes(color) * width for _ in range(height))
    idat = make_chunk(b'IDAT', zlib.compress(raw_data))
    iend = make_chunk(b'IEND', b'')
    return header + ihdr + idat + iend

with open('$TESTS_DIR/fixtures/sample.png', 'wb') as f:
    f.write(create_png(100, 100, [255, 0, 0]))
"
    echo "Test fixture created"
fi

echo "Running tests..."
echo ""

TOTAL_FAILED=0
TOTAL_TESTS=0

for test_script in "$TESTS_DIR"/test_*.sh; do
    if [ -f "$test_script" ]; then
        echo ""
        chmod +x "$test_script"
        if bash "$test_script"; then
            : # Test passed
        else
            TOTAL_FAILED=$((TOTAL_FAILED + 1))
        fi
        TOTAL_TESTS=$((TOTAL_TESTS + 1))
    fi
done

echo ""
echo "========================================"
echo "Test Suite Summary"
echo "========================================"
echo "Test files run: $TOTAL_TESTS"

if [ $TOTAL_FAILED -eq 0 ]; then
    echo "Result: ALL PASSED"
    exit 0
else
    echo "Result: $TOTAL_FAILED test file(s) had failures"
    exit 1
fi
