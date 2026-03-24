#!/bin/bash
set -euo pipefail

# Example MiXeR summary-statistics preparation script
# Adapt the placeholders below to your environment and trait-specific column names.

# --- User-configurable paths ---
SUMSTATS_PY="/path/to/python_convert/sumstats.py"
INPUT_SUMSTATS="/path/to/input_sumstats.tsv.gz"
OUTDIR="/path/to/results/TraitA"
PREFIX="traita"

mkdir -p "${OUTDIR}"

# --- Column mapping examples ---
# Use the arguments that match your summary statistics format.
python "${SUMSTATS_PY}" csv \
  --sumstats "${INPUT_SUMSTATS}" \
  --out "${OUTDIR}/${PREFIX}.csv" \
  --force \
  --a1 A1 \
  --a2 A2 \
  --chr CHR \
  --bp BP \
  --pval P \
  --se SE \
  --snp SNP \
  --beta BETA \
  --head 5 \
  --auto \
  --ncase N_CASE \
  --ncontrol N_CONTROL

python "${SUMSTATS_PY}" zscore \
  --sumstats "${OUTDIR}/${PREFIX}.csv" | \
python "${SUMSTATS_PY}" qc \
  --exclude-ranges 6:26000000-34000000 \
  --max-or 1e37 | \
python "${SUMSTATS_PY}" neff \
  --drop \
  --factor 4 \
  --out "${OUTDIR}/${PREFIX}.noMHC.csv" \
  --force

gzip -f "${OUTDIR}/${PREFIX}.noMHC.csv"
