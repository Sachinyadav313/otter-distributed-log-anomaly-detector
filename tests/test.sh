#!/usr/bin/env bash
set -e

echo "=== [Verifier] Setting up environment paths ==="
export PATH="/root/.local/bin:/opt/venv/bin:/opt/conda/bin:/app/.venv/bin:$HOME/.local/bin:$PATH"

# Ensure pytest is available
if ! command -v pytest &> /dev/null; then
    echo "=== [Verifier] pytest binary not in PATH, installing via pip ==="
    python3 -m pip install --quiet --no-cache-dir pytest
fi

# Locate test_evaluation.py wherever Harbor mounted it (/tests vs /app/tests)
TEST_FILE=$(find /tests /app $(pwd) -name "test_evaluation.py" 2>/dev/null | head -n 1)
echo "=== [Verifier] Found test file at: $TEST_FILE ==="

TEST_DIR=$(dirname "$TEST_FILE")
cd "$TEST_DIR"

echo "=== [Verifier] Running automated evaluation tests ==="
pytest test_evaluation.py -v

echo "=== [Verifier] All tests passed! Writing 1.0 reward ==="
mkdir -p /logs/verifier /verifier /app
echo "1.0" | tee /logs/verifier/reward.txt /verifier/reward.txt /app/reward.txt > /dev/null

echo "=== [Verifier] Verification complete ==="
