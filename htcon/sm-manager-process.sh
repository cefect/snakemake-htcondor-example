#!/usr/bin/env bash
# HTCondor scheduler-side wrapper that runs Snakemake with mamba.

set -euo pipefail

# ARGUMENTS
JOBID_BASE="${1:-unknown_jobid}"

# Hard-coded workflow configuration. Update these to match your setup.
# Paths are resolved relative to the repo root (one level above this script).
SNAKEFILE="Snakefile"

# Snakemake profile directory (must be a directory)
PROFILE="profile/"

# Directory to store log, output and error files.
HTCONDOR_JOBDIR="htcondor/snakemake/${JOBID_BASE}"
CONDA_ENV="${CONDA_ENV:-snakey}"




# SETUP ENVIRONMENT==============
# Note that we need to unset APPTAINER_CACHEDIR in this case but not in the local terminal case because the wrapper
# HTCondor job has a different environment and populating this value causes Snakemake to fail when it tries to write
# to spool (a read-only filesystem from the perspective of the EP job).
#
# For mamba, we still need to source conda's initialization script
# but we use mamba for activation
# For mamba, we need to use 'mamba shell hook' instead of sourcing conda.sh
# For conda, we source the conda.sh script as before

# Ensure we run from the repository root so relative paths resolve.
SCRIPT_DIR="$(dirname "$(readlink -f "$0")")"
REPO_ROOT="$(readlink -f "${SCRIPT_DIR}/..")"
cd "${REPO_ROOT}"

# Initialize mamba, activate env, sanitize env vars, and run Snakemake.
# MAMBA_EXE="${HOME}/miniconda3/bin/mamba"
# eval "$("${MAMBA_EXE}" shell hook --shell bash)"
eval "$(/home/sbryant8/miniconda3/bin/conda shell.bash hook)"


conda activate "${CONDA_ENV}"
unset APPTAINER_CACHEDIR
unset PYTHONPATH

# Ensure HTCondor job directory exists so Snakemake can write logs/outputs there.
mkdir -p "${HTCONDOR_JOBDIR}"
echo "HTCondor job directory: $(readlink -f "${HTCONDOR_JOBDIR}")"


# Diagnostic output: print job info, current working directory and environment
echo "== HTCondor Snakemake wrapper starting =="
echo "Job ID base: ${JOBID_BASE}"
echo "Conda environment: ${CONDA_ENV}"
echo "Current working directory: $(pwd)"
echo "--- Selected environment variables ---"
echo "PATH=${PATH}"
echo "CONDA_PREFIX=${CONDA_PREFIX:-unset}"
echo "SHELL=${SHELL:-unset}"
echo "USER=${USER:-unset}"
echo "--- Full environment (sorted) ---"
env | sort
echo "== End environment dump =="

ls -lR


# ENVIRONMENT CHECK
# Ensure required workflow files exist before attempting to run Snakemake.
if [ ! -f "${SNAKEFILE}" ]; then
	echo "Error: Snakefile '${SNAKEFILE}' not found in $(pwd)" >&2
	exit 1
fi

# The PROFILE may be a file or directory depending on how you configure Snakemake.
if [ ! -e "${PROFILE}" ]; then
	echo "Error: Snakemake profile '${PROFILE}' not found in $(pwd)" >&2
	exit 1
fi

echo "Found Snakefile: $(readlink -f "${SNAKEFILE}")"
echo "Found profile: $(readlink -f "${PROFILE}")"


# EXECUTE the snake handler ==============
echo "== Starting Snakemake execution =="
set -x
snakemake -s "${SNAKEFILE}" --profile "${PROFILE}" --htcondor-jobdir "${HTCONDOR_JOBDIR}"

echo "== Snakemake execution complete =="
