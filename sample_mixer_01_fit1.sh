#!/bin/bash
set -euo pipefail

module load singularity/3.6.4

# --- User-configurable paths ---
MIXER_SIF="/path/to/mixer_latest.sif"
TRAIT1_FILE="/path/to/results/TraitA/traita.noMHC.csv.gz"
OUT_PREFIX="/path/to/results/TraitA/traita.fit.rep${LSB_JOBINDEX}"
EXTRACT_SNPS="/path/to/reference/1000G.EUR.QC.prune_maf0p05_rand2M_r2p8.rep${LSB_JOBINDEX}.snps"
BIM_FILE="/path/to/reference/1000G.EUR.QC.@.bim"
LD_FILE="/path/to/reference/1000G.EUR.QC.@.run4.ld"
LIBBGMG="/tools/mixer/src/build/lib/libbgmg.so"

singularity exec "${MIXER_SIF}" \
  python /tools/mixer/precimed/mixer.py fit1 \
  --trait1-file "${TRAIT1_FILE}" \
  --out "${OUT_PREFIX}" \
  --extract "${EXTRACT_SNPS}" \
  --bim-file "${BIM_FILE}" \
  --ld-file "${LD_FILE}" \
  --lib "${LIBBGMG}"
