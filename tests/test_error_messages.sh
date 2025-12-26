#!/bin/bash

# Test error messages for pngpaste

source "$(dirname "$0")/test_helpers.sh"

echo "=== Error Message Tests ==="

# Test: Usage message on no arguments
stderr_output=$("$PNGPASTE" 2>&1)
assert_stderr_contains "Usage:" "$stderr_output" "No arguments shows usage"

# Test: Version output
stderr_output=$("$PNGPASTE" -v 2>&1)
assert_stderr_contains "pngpaste" "$stderr_output" "Version shows app name"

# Tests that require clipboard access
if clipboard_available; then
    # Test: No clipboard image message
    clear_clipboard
    stderr_output=$("$PNGPASTE" /tmp/test.png 2>&1)
    assert_stderr_contains "No image data" "$stderr_output" \
        "Empty clipboard shows appropriate message"

    # Test: Permission denied message
    if copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"; then
        stderr_output=$("$PNGPASTE" /System/test.png 2>&1)
        assert_stderr_contains "Permission denied" "$stderr_output" \
            "Permission denied shows appropriate message"
    else
        skip_test "Permission denied message" "Could not copy image to clipboard"
    fi

    # Test: Invalid path message
    if copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"; then
        stderr_output=$("$PNGPASTE" /nonexistent/dir/test.png 2>&1)
        assert_stderr_contains "Invalid output path" "$stderr_output" \
            "Invalid path shows appropriate message"
    else
        skip_test "Invalid path message" "Could not copy image to clipboard"
    fi
else
    skip_test "Empty clipboard message" "Clipboard not available"
    skip_test "Permission denied message" "Clipboard not available"
    skip_test "Invalid path message" "Clipboard not available"
fi

print_summary
