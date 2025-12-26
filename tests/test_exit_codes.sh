#!/bin/bash

# Test exit codes for pngpaste

source "$(dirname "$0")/test_helpers.sh"

echo "=== Exit Code Tests ==="

# Test: No arguments
"$PNGPASTE" 2>/dev/null
assert_exit_code 1 $? "No arguments returns EXIT_ERR_USAGE (1)"

# Test: Help flag
"$PNGPASTE" -h 2>/dev/null
assert_exit_code 0 $? "Help flag returns EXIT_SUCCESS (0)"

# Test: Version flag
"$PNGPASTE" -v 2>/dev/null
assert_exit_code 0 $? "Version flag returns EXIT_SUCCESS (0)"

# Test: Unknown flag (getopt returns ? which maps to usage)
"$PNGPASTE" -z 2>/dev/null
assert_exit_code 0 $? "Unknown flag shows help (getopt returns ?)"

# Tests that require clipboard access
if clipboard_available; then
    # Test: No clipboard image
    clear_clipboard
    "$PNGPASTE" /tmp/pngpaste_test_output.png 2>/dev/null
    assert_exit_code 2 $? "Empty clipboard returns EXIT_ERR_NO_CLIPBOARD (2)"

    # Test: Valid clipboard image
    if copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"; then
        "$PNGPASTE" /tmp/pngpaste_test_output.png 2>/dev/null
        assert_exit_code 0 $? "Valid clipboard image returns EXIT_SUCCESS (0)"
        rm -f /tmp/pngpaste_test_output.png
    else
        skip_test "Valid clipboard image" "Could not copy image to clipboard"
    fi

    # Test: Permission denied (write to root-owned directory)
    if copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"; then
        "$PNGPASTE" /System/pngpaste_test.png 2>/dev/null
        assert_exit_code 4 $? "Permission denied returns EXIT_ERR_WRITE_PERM (4)"
    else
        skip_test "Permission denied" "Could not copy image to clipboard"
    fi

    # Test: Invalid path
    if copy_image_to_clipboard "$TESTS_DIR/fixtures/sample.png"; then
        "$PNGPASTE" /nonexistent/directory/test.png 2>/dev/null
        assert_exit_code 5 $? "Invalid path returns EXIT_ERR_WRITE_PATH (5)"
    else
        skip_test "Invalid path" "Could not copy image to clipboard"
    fi
else
    skip_test "Empty clipboard" "Clipboard not available"
    skip_test "Valid clipboard image" "Clipboard not available"
    skip_test "Permission denied" "Clipboard not available"
    skip_test "Invalid path" "Clipboard not available"
fi

print_summary
