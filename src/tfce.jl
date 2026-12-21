# Step 10 of the pipeline (TFCE run only): permute and correct.
# Planned functions:
#   tfce_pvalues(rng, fitted_model, data, config)   LMM: permutations via UnfoldStats, TFCE on observed and permuted z
#   tfce_signflip(rng, differences, config)         F1: sign-flip permutations per subject, TFCE on t values
