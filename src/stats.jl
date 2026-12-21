# Step 8 of the pipeline: test statistics from the fitted models.
# functions:
#   stats(fitted_full, fitted_null, data, model_name)
#       estimate, se, z, p_lrt, p_wald = 2 * ccdf(Normal(), abs(z)), singular, estimated SDs (NaN if a term is not in the model)

function stats(fitted_full, fitted_null, data, model_name)
    # likelihood-ratio test at every time point
    p_lrt = vcat(pvalue(likelihoodratiotest(data, fitted_null, fitted_full))...)

    results = coeftable(fitted_full)

    # Walds T-Test
    fixed_slope = results[isnothing.(results.group) .& (results.coefname .== "condition: difference"), :] # get the condition difference
    z = fixed_slope.estimate ./ fixed_slope.stderror # z-Wert
    p_wald = 2 .* ccdf.(Normal(), abs.(z))   # two-sided

    # Random Effects: estimated SDs of the random effects (NaN if a term is not in the model)
    sd_item_int = _get_sd(results, :item, "(Intercept)")
    sd_item_slope = _get_sd(results, :item, "condition: difference")
    sd_subject_int = _get_sd(results, :subject, "(Intercept)")
    sd_subject_slope = _get_sd(results, :subject, "condition: difference")
    # Residual SD: estimated SD of the residuals
    sd_residual = [fit.σ for fit in modelfit(fitted_full).fits]

    return DataFrame(model = model_name, 
                    channel = fixed_slope.channel,
                    time = fixed_slope.time,
                    estimate = fixed_slope.estimate,
                    se = Float64.(fixed_slope.stderror),
                    p_lrt = p_lrt,
                    z = z,
                    p_wald = p_wald,
                    sd_item_int = sd_item_int,
                    sd_item_slope = sd_item_slope,
                    sd_subj_int = sd_subject_int,
                    sd_subj_slope = sd_subject_slope,
                    sd_residual = sd_residual,
                    singular = MixedModels.issingular(modelfit(fitted_full))
                    )
end

function _get_sd(table, group, coefname)
    # estimated SD of the random effect (NaN if a term is not in the model)
    mask = (table.coefname .== coefname) .& (table.group .=== group)
    rows = table.estimate[mask]
    if length(rows) == 0
        return NaN
    else
        return Float64.(rows)
    end
end