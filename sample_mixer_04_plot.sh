#!/bin/bash

set -euo pipefail

module load singularity/3.6.4

# --- User-configurable paths ---
MIXER_SIF="/path/to/mixer_latest.sif"
FIT2_JSON_PATTERN="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb.fit2.rep@.json"
TEST2_JSON_PATTERN="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb.test.rep@.json"
FIT2_COMBINED_PREFIX="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb.fit2"
TEST2_COMBINED_PREFIX="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb.test"
FINAL_PREFIX="/path/to/results/TraitA_vs_TraitB/traita_vs_traitb"
TRAIT1_LABEL="TraitA"
TRAIT2_LABEL="TraitB"

singularity exec "${MIXER_SIF}" \
  python /tools/mixer/precimed/mixer_figures.py combine \
  --json "${FIT2_JSON_PATTERN}" \
  --out "${FIT2_COMBINED_PREFIX}"

singularity exec "${MIXER_SIF}" \
  python /tools/mixer/precimed/mixer_figures.py combine \
  --json "${TEST2_JSON_PATTERN}" \
  --out "${TEST2_COMBINED_PREFIX}"

for EXT in svg png; do
  singularity exec "${MIXER_SIF}" \
    python /tools/mixer/precimed/mixer_figures.py two \
    --json-fit "${FIT2_COMBINED_PREFIX}.json" \
    --json-test "${TEST2_COMBINED_PREFIX}.json" \
    --out "${FINAL_PREFIX}" \
    --statistic mean std \
    --trait1 "${TRAIT1_LABEL}" \
    --trait2 "${TRAIT2_LABEL}" \
    --ext "${EXT}"
done
