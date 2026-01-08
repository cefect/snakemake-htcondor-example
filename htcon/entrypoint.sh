#!/bin/sh
set -eu

SLEEP_SECS="${1:-30}"

echo "Job started on: $(hostname)"
echo "ProjectName: ${ProjectName:-undefined}"
echo "Sleeping for ${SLEEP_SECS} seconds..."

sleep "${SLEEP_SECS}"

echo "Done."
