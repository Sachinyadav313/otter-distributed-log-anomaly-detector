#!/usr/bin/env bash
set -e

echo "=== [Verifier] Running automated evaluation tests ==="
python3 -m pytest /app/tests/test_evaluation.py -v

echo "=== [Verifier] All tests passed! Writing 1.0 reward ==="
mkdir -p /logs/verifier /verifier /app
echo "1.0" | tee /logs/verifier/reward.txt /verifier/reward.txt /app/reward.txt > /dev/null

echo "=== [Verifier] Verification complete ==="
