#!/bin/bash

# Test output format conversion for pngpaste

source "$(dirname "$0")/test_helpers.sh"

echo "=== Output Format Tests ==="

# Check clipboard availability
if ! clipboard_available; then
    echo "Clipboard not available, skipping format tests"
    skip_test "PNG output" "Clipboard not available"
    skip_test "JPEG output" "Clipboard not available"
    skip_test "GIF output" "Clipboard not available"
    skip_test "TIFF output" "Clipboard not available"
    skip_test "Unknown extension defaults to PNG" "Clipboard not available"
    print_summary
    exit $?
fi

# Create temp directory for test outputs
TEMP_DIR=$(mktemp -d)
trap "rm -rf $TEMP_DIR" EXIT

# Copy test image to clipboard
if ! copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"; then
    echo "Could not copy test image to clipboard, skipping format tests"
    print_summary
    exit 1
fi

# Test PNG output
"$PNGPASTE" "$TEMP_DIR/output.png" 2>/dev/null
assert_exit_code 0 $? "PNG output succeeds"
assert_file_exists "$TEMP_DIR/output.png" "PNG file created"

# Verify PNG format
if file "$TEMP_DIR/output.png" | grep -qi "png"; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: PNG file has correct format"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: PNG file has incorrect format"
fi

# Test JPEG output
copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"
"$PNGPASTE" "$TEMP_DIR/output.jpg" 2>/dev/null
assert_exit_code 0 $? "JPEG output succeeds"
assert_file_exists "$TEMP_DIR/output.jpg" "JPEG file created"

# Verify JPEG format
if file "$TEMP_DIR/output.jpg" | grep -qi "jpeg"; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: JPEG file has correct format"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: JPEG file has incorrect format"
fi

# Test GIF output
copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"
"$PNGPASTE" "$TEMP_DIR/output.gif" 2>/dev/null
assert_exit_code 0 $? "GIF output succeeds"
assert_file_exists "$TEMP_DIR/output.gif" "GIF file created"

# Verify GIF format
if file "$TEMP_DIR/output.gif" | grep -qi "gif"; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: GIF file has correct format"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: GIF file has incorrect format"
fi

# Test TIFF output
copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"
"$PNGPASTE" "$TEMP_DIR/output.tiff" 2>/dev/null
assert_exit_code 0 $? "TIFF output succeeds"
assert_file_exists "$TEMP_DIR/output.tiff" "TIFF file created"

# Verify TIFF format
if file "$TEMP_DIR/output.tiff" | grep -qi "tiff"; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: TIFF file has correct format"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: TIFF file has incorrect format"
fi

# Test unknown extension defaults to PNG
copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"
"$PNGPASTE" "$TEMP_DIR/output.xyz" 2>/dev/null
assert_exit_code 0 $? "Unknown extension succeeds (defaults to PNG)"

if file "$TEMP_DIR/output.xyz" | grep -qi "png"; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: Unknown extension creates PNG format"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: Unknown extension did not create PNG format"
fi

# Test GIF with transparency -> JPEG (alpha compositing)
if [ -f "$TESTS_DIR/fixtures/sample_transparent.gif" ]; then
    copy_image_to_clipboard "$TESTS_DIR/fixtures/sample_transparent.gif"
    "$PNGPASTE" "$TEMP_DIR/from_transparent_gif.jpg" 2>/dev/null
    assert_exit_code 0 $? "GIF with transparency -> JPEG succeeds"
    assert_file_exists "$TEMP_DIR/from_transparent_gif.jpg" "JPEG from transparent GIF created"

    # Verify JPEG format
    if file "$TEMP_DIR/from_transparent_gif.jpg" | grep -qi "jpeg"; then
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_PASSED=$((TESTS_PASSED + 1))
        echo -e "${GREEN}PASS${NC}: Transparent GIF converted to valid JPEG"
    else
        TESTS_RUN=$((TESTS_RUN + 1))
        TESTS_FAILED=$((TESTS_FAILED + 1))
        echo -e "${RED}FAIL${NC}: Transparent GIF did not convert to valid JPEG"
    fi
else
    skip_test "GIF with transparency -> JPEG" "sample_transparent.gif not found"
fi

print_summary
