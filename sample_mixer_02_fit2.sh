#!/bin/bash

set -euo pipefail

module load singularity/3.6.4

# --- User-configurable paths ---
MIXER_SIF="/path/to/mixer_latest.sif"
TRAIT1_FILE="/path/to/results/TraitA/traita.noMHC.csv.gz"
TRAIT2_FILE="/path/to/results/TraitB/traitb.noMHC.csv.gz"
TRAIT1_PARAMS="/path/to/results/TraitA/traita.fit.rep${LSB_JOBINDEX}.json"
TRAIT2_PARAMS="/path/to/results/TraitB/traitb.fit.rep${LSB_JOBINDEX}.json"
OUT_PREFIX="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb.fit2.rep${LSB_JOBINDEX}"
EXTRACT_SNPS="/path/to/reference/1000G.EUR.QC.prune_maf0p05_rand2M_r2p8.rep${LSB_JOBINDEX}.snps"
BIM_FILE="/path/to/reference/1000G.EUR.QC.@.bim"
LD_FILE="/path/to/reference/1000G.EUR.QC.@.run4.ld"
LIBBGMG="/tools/mixer/src/build/lib/libbgmg.so"

singularity exec "${MIXER_SIF}" \
  python /tools/mixer/precimed/mixer.py fit2 \
  --trait1-file "${TRAIT1_FILE}" \
  --trait2-file "${TRAIT2_FILE}" \
  --trait1-params-file "${TRAIT1_PARAMS}" \
  --trait2-params-file "${TRAIT2_PARAMS}" \
  --out "${OUT_PREFIX}" \
  --extract "${EXTRACT_SNPS}" \
  --bim-file "${BIM_FILE}" \
  --ld-file "${LD_FILE}" \
  --lib "${LIBBGMG}"
