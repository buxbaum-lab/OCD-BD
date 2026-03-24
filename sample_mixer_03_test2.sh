#!/bin/bash

set -euo pipefail

module load singularity/3.6.4

# --- User-configurable paths ---
MIXER_SIF="/path/to/mixer_latest.sif"
TRAIT1_FILE="/path/to/results/TraitA/traita.noMHC.csv.gz"
TRAIT2_FILE="/path/to/results/TraitB/traitb.noMHC.csv.gz"
FIT2_PARAMS="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb.fit2.rep${LSB_JOBINDEX}.json"
OUT_PREFIX="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb.test.rep${LSB_JOBINDEX}"
BIM_FILE="/path/to/reference/1000G.EUR.QC.@.bim"
LD_FILE="/path/to/reference/1000G.EUR.QC.@.run4.ld"
LIBBGMG="/tools/mixer/src/build/lib/libbgmg.so"

singularity exec "${MIXER_SIF}" \
  python /tools/mixer/precimed/mixer.py test2 \
  --trait1-file "${TRAIT1_FILE}" \
  --trait2-file "${TRAIT2_FILE}" \
  --load-params-file "${FIT2_PARAMS}" \
  --out "${OUT_PREFIX}" \
  --bim-file "${BIM_FILE}" \
  --ld-file "${LD_FILE}" \
  --lib "${LIBBGMG}"
