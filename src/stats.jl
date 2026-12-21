# Step 8 of the pipeline: test statistics from the fitted models.
# Planned functions:
#   stats(fitted_full, fitted_null, data, model_name)
#       estimate, se, z, p_lrt, p_wald = 2 * ccdf(Normal(), abs(z)), singular, estimated SDs (NaN if a term is not in the model)
