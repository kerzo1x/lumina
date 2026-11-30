#!/bin/bash
# CI check: runs devscripts/vk_check.txt (every Lumina pass, shadows on) under Vulkan validation and fails on any
# error that is not a known VulkanMod one (docs/VULKAN.md), on a crash, or if the scene does not reach its end.
# Needs a Vulkan driver and a display; on a machine without a GPU: lavapipe + Xvfb, as in .github/workflows/ci.yml:
#   VK_DRIVER_FILES=/usr/share/vulkan/icd.d/lvp_icd*.json xvfb-run -a devscripts/ci-validate.sh [core|sync]
set -uo pipefail
cd "$(dirname "$0")/.."
MODE=${1:-core}
bash devscripts/fetch-libs.sh || exit 1
RUN=run; VVL=$MODE; . devscripts/vvl-env.sh
rm -rf run/saves/CITest
./gradlew runDevClient -PluminaScript="$(pwd)/devscripts/vk_check.txt" -PluminaNewWorld=CITest -PluminaSeed=2026 \
    --console=plain > run/gradle-run.log 2>&1
CODE=$?

FAIL=0
if [ $CODE -ne 0 ]; then echo "::error::game exited with $CODE"; FAIL=1; fi
if ls run/hs_err_pid*.log >/dev/null 2>&1; then echo "::error::JVM crash"; grep -E '^(C|j)  ' run/hs_err_pid*.log | head -15; FAIL=1; fi
grep -q '\[dev\] fps turned =' run/logs/lumina.log 2>/dev/null || { echo "::error::the scene did not reach its end"; FAIL=1; }
grep -qE 'shaders are disabled for this session|failed=true' run/logs/lumina.log 2>/dev/null && { echo "::error::Lumina turned itself off"; grep -E 'ERROR' run/logs/lumina.log | head -5; FAIL=1; }
ERRORS=$(grep -cE '^Validation (Error|Warning)' run/vvl.log 2>/dev/null || true)
if [ "${ERRORS:-0}" -gt 0 ]; then
    echo "::error::$ERRORS new validation messages"
    grep -ohE 'VUID-[A-Za-z0-9_-]+|UNASSIGNED-[A-Za-z0-9_.-]+|SYNC-[A-Z_-]+|WARNING-[A-Za-z_-]+' run/vvl.log | sort | uniq -c | sort -rn
    FAIL=1
fi
[ $FAIL -eq 0 ] && echo "validation ($MODE): clean"
exit $FAIL
