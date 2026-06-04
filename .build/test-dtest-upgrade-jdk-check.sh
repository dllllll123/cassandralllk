#!/bin/bash
# Lightweight self-check for the JDK validation logic in run-python-dtests.sh

echo "Setting up mock environment..."
MOCK_DIR=$(mktemp -d)
mkdir -p "${MOCK_DIR}/bin"

# Mock ant and virtualenv to pass preconditions
cat << 'EOF' > "${MOCK_DIR}/bin/ant"
#!/bin/bash
exit 0
EOF

cat << 'EOF' > "${MOCK_DIR}/bin/virtualenv"
#!/bin/bash
exit 0
EOF

# Mock Java to simulate JDK 17
cat << 'EOF' > "${MOCK_DIR}/bin/java"
#!/bin/bash
if [ "$1" == "-version" ]; then
    echo 'openjdk version "17.0.2" 2022-01-18' >&2
else
    exit 0
fi
EOF

chmod +x "${MOCK_DIR}"/bin/*
export PATH="${MOCK_DIR}/bin:$PATH"

SCRIPT_PATH="$(cd "$(dirname "$0")" && pwd)/run-python-dtests.sh"

echo "========================================"
echo "Test 1: dtest-upgrade with JDK 17 should fail"
echo "========================================"
# Note: we only care about the JDK check branch exiting with code 1 and printing the specific message.
OUTPUT_FAIL=$($SCRIPT_PATH -a dtest-upgrade 2>&1)
EXIT_CODE_FAIL=$?

if [ $EXIT_CODE_FAIL -eq 1 ] && [[ "$OUTPUT_FAIL" == *"Invalid JDK17. Only overlapping supported JDKs can be used when upgrading"* ]]; then
    echo "✅ Test 1 Passed: Correctly caught dtest-upgrade with JDK 17."
else
    echo "❌ Test 1 Failed."
    echo "Output: $OUTPUT_FAIL"
    exit 1
fi

echo "========================================"
echo "Test 2: normal dtest with JDK 17 should pass the JDK check"
echo "========================================"
# It might fail later due to other missing dependencies/build files, but it shouldn't fail on the JDK 17 check
OUTPUT_PASS=$($SCRIPT_PATH -a dtest 2>&1)
EXIT_CODE_PASS=$?

if [[ "$OUTPUT_PASS" != *"Invalid JDK17"* ]]; then
    echo "✅ Test 2 Passed: Normal dtest did not trigger the JDK 17 upgrade check."
else
    echo "❌ Test 2 Failed: Normal dtest triggered the JDK 17 upgrade check."
    echo "Output: $OUTPUT_PASS"
    exit 1
fi

echo "========================================"
echo "All tests passed successfully!"
rm -rf "${MOCK_DIR}"
