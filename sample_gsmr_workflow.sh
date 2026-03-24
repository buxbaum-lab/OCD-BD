#!/bin/bash
set -euo pipefail

# ------------------------------
# 1. User-configurable resources
# ------------------------------
RAW_DIR="/path/to/raw_sumstats"
WORK_DIR="/path/to/gsmr_results"
REF_DIR="/path/to/reference_files/GSMRfiles/1000G_EUR_Phase3_plink"
MBFILE="${REF_DIR}/mbfile.txt"

mkdir -p "${WORK_DIR}"

# ------------------------------
# 2. Reformat summary statistics
# ------------------------------
# Output columns required here: SNP A1 A2 freq b se p N


# ------------------------------------
# 3. Create exposure and outcome lists
# ------------------------------------
# Format: <label> <tab> <path_to_GSMR_stats_file>

EXPOSURE_LIST="${WORK_DIR}/exposures.txt"
OUTCOME_LIST="${WORK_DIR}/outcomes.txt"

echo -e "TraitA\t${WORK_DIR}/traitA_GSMR_stats.txt" > "${EXPOSURE_LIST}"

echo -e "TraitB\t${WORK_DIR}/traitB_GSMR_stats.txt" > "${OUTCOME_LIST}"
echo -e "TraitC\t${WORK_DIR}/traitC_GSMR_stats.txt" >> "${OUTCOME_LIST}"
echo -e "TraitD\t${WORK_DIR}/traitD_GSMR_stats.txt" >> "${OUTCOME_LIST}"

# -----------------
# 4. Run GSMR
# -----------------
gcta64 \
  --mbfile "${MBFILE}" \
  --gsmr-file "${EXPOSURE_LIST}" "${OUTCOME_LIST}" \
  --clump-r2 0.01 \
  --gwas-thresh 5e-8 \
  --heidi-thresh 0.01 \
  --gsmr-direction 2 \
  --effect-plot \
  --out "${WORK_DIR}/gsmr_results_traitA_vs_psych"
