# Script for running bidirectional TwoSampleMR analyses with MR-PRESSO and sensitivity metrics.

`%notin%` <- Negate(`%in%`)

library(dplyr)
library(data.table)
library(TwoSampleMR)
library(MRPRESSO)

# -----------------------
# 1. Helper functions
# -----------------------
run_mrpresso <- function(dat, NbDistribution = 10000, alpha = 0.05) {
  d <- dat %>%
    dplyr::select(SNP, beta.exposure, beta.outcome, se.exposure, se.outcome) %>%
    dplyr::filter(
      is.finite(beta.exposure), is.finite(beta.outcome),
      is.finite(se.exposure), is.finite(se.outcome)
    )

  if (nrow(d) < 4) {
    return(list(
      note = paste0("MR-PRESSO not run: only ", nrow(d), " valid instruments."),
      n_instruments = nrow(d)
    ))
  }

  presso_input <- data.frame(
    SNP = d$SNP,
    BetaExposure = d$beta.exposure,
    BetaOutcome = d$beta.outcome,
    SdExposure = d$se.exposure,
    SdOutcome = d$se.outcome
  )

  set.seed(1)
  out <- mr_presso(
    BetaOutcome = "BetaOutcome",
    BetaExposure = "BetaExposure",
    SdOutcome = "SdOutcome",
    SdExposure = "SdExposure",
    OUTLIERtest = TRUE,
    DISTORTIONtest = TRUE,
    data = presso_input,
    NbDistribution = NbDistribution,
    SignifThreshold = alpha
  )

  out$n_instruments <- nrow(d)
  out
}

calc_f_stats <- function(dat) {
  d <- dat %>%
    dplyr::mutate(F_snp = (beta.exposure / se.exposure)^2)

  list(
    per_snp = d %>% dplyr::select(SNP, beta.exposure, se.exposure, F_snp),
    mean_F = mean(d$F_snp, na.rm = TRUE),
    n_snps = sum(is.finite(d$F_snp))
  )
}

effective_n_cc <- function(ncase, ncontrol) {
  4 / (1 / ncase + 1 / ncontrol)
}

min_detectable_effect <- function(N, r2_total, power = 0.80, alpha = 0.05,
                                  outcome_type = c("continuous", "binary")) {
  outcome_type <- match.arg(outcome_type)

  if (!is.finite(N) || N <= 0 || !is.finite(r2_total) || r2_total <= 0) {
    return(list(note = "Cannot compute: N or R2_total missing/invalid.", N = N, r2_total = r2_total))
  }

  z_alpha2 <- stats::qnorm(1 - alpha / 2)
  z_power <- stats::qnorm(power)
  beta_min <- (z_alpha2 + z_power) * sqrt((1 - r2_total) / (N * r2_total))

  if (outcome_type == "continuous") {
    list(beta_min = beta_min)
  } else {
    list(logOR_min = beta_min, OR_min = exp(beta_min))
  }
}

run_steiger_sensitivity <- function(dat) {
  d <- dat
  steiger_msg <- NULL

  if ("add_rsq" %in% getNamespaceExports("TwoSampleMR")) {
    d <- TwoSampleMR::add_rsq(d)
  }

  if ("steiger_filtering" %in% getNamespaceExports("TwoSampleMR")) {
    d2 <- TwoSampleMR::steiger_filtering(d)
  } else {
    steiger_msg <- "TwoSampleMR::steiger_filtering() not found in this installation."
    d2 <- d
  }

  if ("steiger_dir" %in% names(d2)) {
    d_keep <- d2 %>% dplyr::filter(steiger_dir)
  } else {
    d_keep <- d2
  }

  list(
    steiger_dat = d2,
    dat_kept = d_keep,
    n_before = nrow(dat),
    n_after = nrow(d_keep),
    note = steiger_msg
  )
}

calc_I2GX <- function(dat) {
  bx <- dat$beta.exposure
  se_bx <- dat$se.exposure

  w <- 1 / (se_bx^2)
  bx_bar <- sum(w * bx) / sum(w)
  Qx <- sum(w * (bx - bx_bar)^2)
  df <- length(bx) - 1
  I2_weighted <- max(0, (Qx - df) / Qx)

  bx_bar_unw <- mean(bx)
  Qx_unw <- sum((bx - bx_bar_unw)^2)
  df_unw <- length(bx) - 1
  I2_unweighted <- max(0, (Qx_unw - df_unw) / Qx_unw)

  list(
    I2_weighted = I2_weighted,
    I2_unweighted = I2_unweighted
  )
}

steiger_summary <- function(steiger_dat) {
  if (!"steiger_dir" %in% names(steiger_dat)) {
    return(NULL)
  }

  n_true <- sum(steiger_dat$steiger_dir == TRUE, na.rm = TRUE)
  n_false <- sum(steiger_dat$steiger_dir == FALSE, na.rm = TRUE)
  pct_true <- 100 * n_true / (n_true + n_false)

  list(
    N_false = n_false,
    N_true = n_true,
    percent_true = pct_true
  )
}

calc_total_R2 <- function(dat) {
  d <- dat %>%
    dplyr::filter(eaf.exposure > 0 & eaf.exposure < 1) %>%
    dplyr::mutate(r2 = 2 * eaf.exposure * (1 - eaf.exposure) * beta.exposure^2)

  sum(d$r2, na.rm = TRUE)
}

classify_effect <- function(est, type = c("OR", "beta")) {
  type <- match.arg(type)

  if (type == "OR") {
    if (est < 1.2) return("Small")
    if (est < 1.6) return("Medium")
    return("Large")
  }

  if (abs(est) < 0.2) return("Small")
  if (abs(est) < 0.6) return("Medium")
  "Large"
}

# -----------------------------
# 2. Main analysis function
# -----------------------------
perform_mr_analysis <- function(exposure_file, outcome_file, label) {
  ivs <- read_exposure_data(
    filename = exposure_file,
    sep = "\t", snp_col = "SNP", chr_col = "chr",
    effect_allele_col = "effect_allele", other_allele_col = "other_allele",
    beta_col = "beta", se_col = "se", pval_col = "pval",
    eaf_col = "eaf", ncase_col = "ncase", ncontrol_col = "ncontrol"
  )

  outdat <- read_outcome_data(
    filename = outcome_file,
    sep = "\t", snp_col = "SNP", chr_col = "chr",
    effect_allele_col = "effect_allele", other_allele_col = "other_allele",
    beta_col = "beta", se_col = "se", pval_col = "pval",
    eaf_col = "eaf", ncase_col = "ncase", ncontrol_col = "ncontrol"
  )

  dat <- harmonise_data(ivs, outdat, action = 1)
  n_harm <- nrow(dat)

  fstats <- calc_f_stats(dat)
  pct_F_gt_10 <- if (nrow(fstats$per_snp) > 0) {
    100 * mean(fstats$per_snp$F_snp > 10, na.rm = TRUE)
  } else {
    NA_real_
  }

  i2gx <- calc_I2GX(dat)
  r2_total <- calc_total_R2(dat)
  r2_percent <- 100 * r2_total

  ncase_out <- suppressWarnings(max(dat$ncase.outcome, na.rm = TRUE))
  nctrl_out <- suppressWarnings(max(dat$ncontrol.outcome, na.rm = TRUE))
  is_binary_outcome <- is.finite(ncase_out) && is.finite(nctrl_out) &&
    ncase_out > 0 && nctrl_out > 0

  if (is_binary_outcome) {
    outcome_N <- ncase_out + nctrl_out
    outcome_case_prop <- ncase_out / outcome_N
    Neff <- effective_n_cc(ncase_out, nctrl_out)

    power_out <- min_detectable_effect(
      N = Neff,
      r2_total = r2_total,
      power = 0.80,
      alpha = 0.05,
      outcome_type = "binary"
    )

    power_metric <- power_out$OR_min
    power_metric_type <- "OR"
    effect_size <- if (is.finite(power_metric)) classify_effect(power_metric, "OR") else NA_character_
  } else {
    outcome_case_prop <- NA_real_
    outcome_N <- suppressWarnings(max(dat$samplesize.outcome, na.rm = TRUE))
    if (!is.finite(outcome_N) || outcome_N <= 0) outcome_N <- NA_real_

    power_out <- min_detectable_effect(
      N = outcome_N,
      r2_total = r2_total,
      power = 0.80,
      alpha = 0.05,
      outcome_type = "continuous"
    )

    power_metric <- power_out$beta_min
    power_metric_type <- "beta"
    effect_size <- if (is.finite(power_metric)) classify_effect(power_metric, "beta") else NA_character_
  }

  res <- mr(dat)
  res_single <- mr_singlesnp(dat)
  het <- mr_heterogeneity(dat)
  pleio <- mr_pleiotropy_test(dat)
  loo <- mr_leaveoneout(dat)
  mrp <- run_mrpresso(dat, NbDistribution = 10000, alpha = 0.05)

  steiger <- run_steiger_sensitivity(dat)
  steiger_counts <- steiger_summary(steiger$steiger_dat)

  res_steiger <- NULL
  if (nrow(steiger$dat_kept) >= 3) {
    res_steiger <- mr(steiger$dat_kept)
  }

  p1 <- mr_forest_plot(res_single)
  p2 <- mr_scatter_plot(res, dat)
  p3 <- mr_funnel_plot(res_single)
  p4 <- mr_leaveoneout_plot(loo)

  list(
    label = label,
    main = res,
    single = res_single,
    heterogeneity = het,
    pleiotropy = pleio,
    leaveoneout = loo,
    harmonised_dat = dat,
    mr_presso = mrp,
    plots = list(forest = p1, scatter = p2, funnel = p3, loo = p4),
    supplement = list(
      n_harmonised_snps = n_harm,
      r2 = r2_total,
      r2_percent = r2_percent,
      outcome_N = outcome_N,
      outcome_case_prop = outcome_case_prop,
      power_80 = power_metric,
      power_80_type = power_metric_type,
      effect_size = effect_size,
      mF = fstats$mean_F,
      pct_F_gt_10 = pct_F_gt_10,
      I2GX_unweighted = i2gx$I2_unweighted,
      I2GX_weighted = i2gx$I2_weighted,
      steiger_N_false = if (!is.null(steiger_counts)) steiger_counts$N_false else NA_integer_,
      steiger_N_true = if (!is.null(steiger_counts)) steiger_counts$N_true else NA_integer_,
      steiger_pct_true = if (!is.null(steiger_counts)) steiger_counts$percent_true else NA_real_
    ),
    instrument_strength = list(per_snp_F = fstats$per_snp),
    steiger = list(
      steiger_dat = steiger$steiger_dat,
      dat_kept = steiger$dat_kept,
      mr_results_steiger_filtered = res_steiger,
      n_before = steiger$n_before,
      n_after = steiger$n_after,
      note = steiger$note
    )
  )
}

# -----------------------------
# Optional prep step:
# subset exposure summary stats to IV SNPs
# -----------------------------
subset_exposure_to_iv <- function(sumstats_file, iv_file, out_file) {
  df <- data.table::fread(sumstats_file)
  iv <- data.table::fread(iv_file, header = FALSE)
  tmp <- df[df$SNP %in% iv$V1]
  data.table::fwrite(tmp, out_file, sep = "\t", quote = FALSE)
}

# Example:
# subset_exposure_to_iv(
#   sumstats_file = file.path(INPUT_DIR, "traitA_MR_stats.txt"),
#   iv_file = file.path(INPUT_DIR, "iv_traitA_traitB.txt"),
#   out_file = file.path(INPUT_DIR, "df_traitA_iv_for_traitB.txt")
# )

# -----------------------------
# User-configurable paths
# -----------------------------
INPUT_DIR <- "/path/to/twosampleMR_inputs"
OUTPUT_DIR <- "/path/to/twosampleMR_results"

dir.create(OUTPUT_DIR, recursive = TRUE, showWarnings = FALSE)

# -----------------------------
# Example bidirectional analyses
# -----------------------------
analyses <- list(
  list(
    exposure = file.path(INPUT_DIR, "df_traitA_iv_for_traitB.txt"),
    outcome  = file.path(INPUT_DIR, "traitB_MR_stats.txt"),
    label    = "TraitA > TraitB",
    out_rds  = file.path(OUTPUT_DIR, "traitA_to_traitB_results.rds")
  ),
  list(
    exposure = file.path(INPUT_DIR, "df_traitB_iv_for_traitA.txt"),
    outcome  = file.path(INPUT_DIR, "traitA_MR_stats.txt"),
    label    = "TraitB > TraitA",
    out_rds  = file.path(OUTPUT_DIR, "traitB_to_traitA_results.rds")
  ),
  list(
    exposure = file.path(INPUT_DIR, "df_traitA_iv_for_traitB_no_borderline_snps.txt"),
    outcome  = file.path(INPUT_DIR, "traitB_MR_stats.txt"),
    label    = "TraitA > TraitB (remove borderline SNPs)",
    out_rds  = file.path(OUTPUT_DIR, "traitA_to_traitB_no_borderline_results.rds")
  )
)

for (job in analyses) {
  res <- perform_mr_analysis(job$exposure, job$outcome, job$label)
  saveRDS(res, job$out_rds)
}
