#!/bin/bash

# Test framework utilities for pngpaste

TESTS_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(dirname "$TESTS_DIR")"
PNGPASTE="$PROJECT_DIR/pngpaste"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

TESTS_RUN=0
TESTS_PASSED=0
TESTS_FAILED=0
TESTS_SKIPPED=0

# Copy image to clipboard using osascript
copy_image_to_clipboard() {
    local image_path="$1"
    osascript -e "set the clipboard to (read (POSIX file \"$image_path\") as TIFF picture)" 2>/dev/null
    return $?
}

# Clear clipboard
clear_clipboard() {
    osascript -e "set the clipboard to \"\"" 2>/dev/null
}

# Check if clipboard operations are available
clipboard_available() {
    # Try a simple clipboard operation
    osascript -e "get the clipboard" &>/dev/null
    return $?
}

# Assert exit code matches expected
assert_exit_code() {
    local expected=$1
    local actual=$2
    local test_name=$3

    TESTS_RUN=$((TESTS_RUN + 1))
    if [ "$actual" -eq "$expected" ]; then
        echo -e "${GREEN}PASS${NC}: $test_name (exit code $actual)"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}FAIL${NC}: $test_name (expected $expected, got $actual)"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# Assert file exists
assert_file_exists() {
    local file_path=$1
    local test_name=$2

    TESTS_RUN=$((TESTS_RUN + 1))
    if [ -f "$file_path" ]; then
        echo -e "${GREEN}PASS${NC}: $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}FAIL${NC}: $test_name (file not found: $file_path)"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# Assert stderr contains string
assert_stderr_contains() {
    local expected="$1"
    local actual="$2"
    local test_name="$3"

    TESTS_RUN=$((TESTS_RUN + 1))
    if echo "$actual" | grep -q "$expected"; then
        echo -e "${GREEN}PASS${NC}: $test_name"
        TESTS_PASSED=$((TESTS_PASSED + 1))
        return 0
    else
        echo -e "${RED}FAIL${NC}: $test_name (expected stderr to contain '$expected')"
        echo -e "       Actual: $actual"
        TESTS_FAILED=$((TESTS_FAILED + 1))
        return 1
    fi
}

# Skip test with message
skip_test() {
    local test_name="$1"
    local reason="$2"

    TESTS_RUN=$((TESTS_RUN + 1))
    TESTS_SKIPPED=$((TESTS_SKIPPED + 1))
    echo -e "${YELLOW}SKIP${NC}: $test_name ($reason)"
}

# Print test summary
print_summary() {
    echo ""
    echo "================================"
    echo "Tests run: $TESTS_RUN"
    echo -e "Passed: ${GREEN}$TESTS_PASSED${NC}"
    echo -e "Failed: ${RED}$TESTS_FAILED${NC}"
    if [ "$TESTS_SKIPPED" -gt 0 ]; then
        echo -e "Skipped: ${YELLOW}$TESTS_SKIPPED${NC}"
    fi
    echo "================================"

    if [ "$TESTS_FAILED" -gt 0 ]; then
        return 1
    fi
    return 0
}
