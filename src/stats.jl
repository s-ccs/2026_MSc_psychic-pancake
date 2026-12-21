# Step 8 of the pipeline: test statistics from the fitted models.
# functions:
#   stats(fitted_full, fitted_null, data, model_name)
#       estimate, se, z, p_lrt, p_wald = 2 * ccdf(Normal(), abs(z)), singular, estimated SDs (NaN if a term is not in the model)

function stats(fitted_full, fitted_null, data, model_name)
    # likelihood-ratio test at every time point
    p_lrt = vcat(pvalue(likelihoodratiotest(data, fitted_null, fitted_full))...)

    table = coeftable(fitted_full)

    # Walds T-Test
    table = table[isnothing.(table.group) .& (table.coefname .== "condition: difference"), :] # get the condition difference
    table.z = table.estimate ./ table.stderror # z-Wert
    table.p_wald = 2 .* ccdf.(Normal(), abs.(table.z))   # two-sided

    return DataFrame(model = model_name, 
                    channel = table.channel,
                    time = table.time,
                    estimate = table.estimate, 
                    se = Float64.(table.stderror), 
                    p_lrt = p_lrt,
                    z = table.z,
                    p_wald = table.p_wald,
                    singular = MixedModels.issingular(modelfit(fitted_full))
                    )
end