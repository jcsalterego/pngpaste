#!/bin/bash

# Test stdout and base64 output for pngpaste

source "$(dirname "$0")/test_helpers.sh"

echo "=== Stdout Output Tests ==="

# Check clipboard availability
if ! clipboard_available; then
    echo "Clipboard not available, skipping stdout tests"
    skip_test "Stdout output succeeds" "Clipboard not available"
    skip_test "Stdout contains PNG data" "Clipboard not available"
    skip_test "Base64 output succeeds" "Clipboard not available"
    skip_test "Base64 output is valid" "Clipboard not available"
    print_summary
    exit $?
fi

# Copy test image to clipboard
if ! copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"; then
    echo "Could not copy test image to clipboard"
    print_summary
    exit 1
fi

# Test stdout binary output
output=$("$PNGPASTE" - 2>/dev/null)
assert_exit_code 0 $? "Stdout output succeeds"

# Verify it's valid PNG data (check for PNG signature bytes)
# PNG signature: 89 50 4E 47 0D 0A 1A 0A
if echo "$output" | head -c 8 | od -A n -t x1 | tr -d ' \n' | grep -qi "89504e470d0a1a0a"; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: Stdout contains PNG signature"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: Stdout does not contain PNG signature"
fi

# Test base64 output
copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"
base64_output=$("$PNGPASTE" -b 2>/dev/null)
assert_exit_code 0 $? "Base64 output succeeds"

# Verify it's valid base64 (should decode successfully)
if echo "$base64_output" | base64 -d > /dev/null 2>&1; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: Base64 output is valid"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: Base64 output is invalid"
fi

# Verify decoded base64 is valid PNG
decoded=$(echo "$base64_output" | base64 -d 2>/dev/null)
if echo "$decoded" | head -c 8 | od -A n -t x1 | tr -d ' \n' | grep -qi "89504e470d0a1a0a"; then
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_PASSED=$((TESTS_PASSED + 1))
    echo -e "${GREEN}PASS${NC}: Decoded base64 contains PNG signature"
else
    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_FAILED=$((TESTS_FAILED + 1))
    echo -e "${RED}FAIL${NC}: Decoded base64 does not contain PNG signature"
fi

print_summary
