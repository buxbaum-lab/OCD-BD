#!/bin/bash
set -euo pipefail

# -----------------------------
# 1. User-configurable resources
# -----------------------------
LDSC_DIR="/path/to/ldsc"
MUNGE="${LDSC_DIR}/munge_sumstats.py"
LDSC="${LDSC_DIR}/ldsc.py"

HM3_SNPLIST="/path/to/reference/w_hm3.snplist"
EUR_LD_CHR="/path/to/reference/eur_w_ld_chr/"

RAW_DIR="/path/to/raw_sumstats"
MUNGED_DIR="/path/to/munged_sumstats"
RESULTS_DIR="/path/to/ldsc_results"

mkdir -p "${MUNGED_DIR}" "${RESULTS_DIR}"

## Example 1: trait that needs VCF-style header cleanup
gunzip -c "${RAW_DIR}/TraitB_input.vcf.tsv.gz" | \
  grep -v '^##' > "${RAW_DIR}/TraitB_input.ma"

python "${MUNGE}" \
  --sumstats "${RAW_DIR}/TraitB_input.ma" \
  --out "${MUNGED_DIR}/traitb_clinical" \
  --merge-alleles "${HM3_SNPLIST}" \
  --chunksize 500000 \
  --snp ID \
  --N-cas-col NCAS \
  --N-con-col NCON

## Example 2: trait that is already formatted
python "${MUNGE}" \
  --sumstats "${RAW_DIR}/TraitC_clinical.gz" \
  --out "${MUNGED_DIR}/traitc_clinical" \
  --merge-alleles "${HM3_SNPLIST}" \
  --chunksize 500000 \
  --N-cas-col Nca \
  --N-con-col Nco

python "${MUNGE}" \
  --sumstats "${RAW_DIR}/TraitC_community.gz" \
  --out "${MUNGED_DIR}/traitc_community" \
  --merge-alleles "${HM3_SNPLIST}" \
  --chunksize 500000 \
  --N-cas-col Nca \
  --N-con-col Nco

# -----------------------------
# 2. Pairwise rg analyses
# -----------------------------
# TraitA is the anchor phenotype in this example.
TRAIT_A="${MUNGED_DIR}/traita.sumstats.gz"

python "${LDSC}" \
  --rg "${TRAIT_A},${MUNGED_DIR}/traitb_clinical.sumstats.gz" \
  --ref-ld-chr "${EUR_LD_CHR}" \
  --w-ld-chr "${EUR_LD_CHR}" \
  --out "${RESULTS_DIR}/rg_traita_traitb-clinical"

python "${LDSC}" \
  --rg "${TRAIT_A},${MUNGED_DIR}/traitc_clinical.sumstats.gz" \
  --ref-ld-chr "${EUR_LD_CHR}" \
  --w-ld-chr "${EUR_LD_CHR}" \
  --out "${RESULTS_DIR}/rg_traita_traitc-clinical"

python "${LDSC}" \
  --rg "${TRAIT_A},${MUNGED_DIR}/traitc_community.sumstats.gz" \
  --ref-ld-chr "${EUR_LD_CHR}" \
  --w-ld-chr "${EUR_LD_CHR}" \
  --out "${RESULTS_DIR}/rg_traita_traitc-community"

python "${LDSC}" \
  --rg "${TRAIT_A},${MUNGED_DIR}/traitd_clinical.sumstats.gz" \
  --ref-ld-chr "${EUR_LD_CHR}" \
  --w-ld-chr "${EUR_LD_CHR}" \
  --out "${RESULTS_DIR}/rg_traita_traitd-clinical"
