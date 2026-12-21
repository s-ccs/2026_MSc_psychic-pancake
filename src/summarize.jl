# Raw results to measures (summary tables).
# Functions:
#   load_raw(run, config)               all raw .arrow files of one run in one table, plus p_main
#                                       (main p-value per row: LRT for the LMMs, paired t-test for F1)
#   _mean_or_nan(x)                     helper: mean without missing values; NaN if there are only missing values
#   summarize_per_time(raw, config)     one row per condition × analysis × channel × time point:
#                                       n_rep, n_sig, type1_rate with 95 % Wilson CI, type1_rate_wald,
#                                       singular_rate, mean_sd_*, effective ratios (item and subject)
#   summarize_familywise(raw, config)   one row per condition × analysis: fw_uncorrected, fw_bonferroni
#                                       (TODO: fw_tfce from raw_tfce/, Wilson CI)

# Read all raw .arrow files of one run (e.g. "dev") into one BIIIG table.
function load_raw(run, config)
    folder = joinpath(config.results_dir, run, "raw")
    files = filter(endswith(".arrow"), readdir(folder; join = true))
    raw = reduce(vcat, [DataFrame(Arrow.Table(f)) for f in files]; cols = :union)

    # F1 has p_t and LMMs ahve p_lrt. p_main is the p value to be used depending on the test
    # one main p-value per row: LRT for the LMMs, paired t-test for F1
    p_main = Vector{Float64}(undef, nrow(raw))   # empty vector with one slot per row
    for i in 1:nrow(raw)
        if raw.model[i] == "F1"
            p_main[i] = raw.p_t[i]
        else
            p_main[i] = raw.p_lrt[i]
        end
    end
    raw.p_main = p_main

    return raw
end

# Mean that ignores missing values; NaN if there are only missing values
# (e.g. Wald p-values or singular fits for F1, which has neither).
function _mean_or_nan(x)
    if all(ismissing, x)
        # no value at all (e.g. column that F1 does not have)
        return NaN
    else
        # mean over the values that are not missing
        return mean(skipmissing(x))
    end
end



# One row per condition × analysis × channel × time point.
# Main test: LRT for the LMMs, paired t-test for F1.
function summarize_per_time(raw, config)
	raw = copy(raw)

	group_columns = [:design, :model, :ratio_item_int, :ratio_item_slope, :channel, :weight, :time, :basis]
    per_condition_rows = NamedTuple[]

    for group in groupby(raw, group_columns)
        significant = group.p_main .< config.alpha

        push!(per_condition_rows, (;
                design =group.design[1],
                model =group.model[1],
                ratio_item_int =group.ratio_item_int[1],
                ratio_item_slope =group.ratio_item_slope[1],
                channel =group.channel[1],
                weight =group.weight[1],
                time =group.time[1],
                basis =group.basis[1],
                n_rep = nrow(group),
                n_sig = sum(significant),
                type1_rate = mean(significant),
                type1_rate_wald = _mean_or_nan(group.p_wald .< config.alpha),
                singular_rate = _mean_or_nan(group.singular),
                mean_sd_item_int = _mean_or_nan(group.sd_item_int),
                mean_sd_item_slope = _mean_or_nan(group.sd_item_slope),
                mean_sd_subj_int = _mean_or_nan(group.sd_subj_int),
                mean_sd_subj_slope = _mean_or_nan(group.sd_subj_slope),
                mean_sd_residual = _mean_or_nan(group.sd_residual),
                ))
    end 
    summary = DataFrame(per_condition_rows)

    # 95 % Wilson interval of the Type I error rate (better than the normal approximation near .05)
    # method = wilson because, clopper_pearson(default) is "usually too conservative"
    ci = confint.(BinomialTest.(summary.n_sig, summary.n_rep); level = 0.95, method = :wilson)
    summary.ci_low = first.(ci)
    summary.ci_high = last.(ci)

    # effective ratio = grid ratio × |basis(t)| × |channel weight|
    summary.eff_ratio_item_int = summary.ratio_item_int .* abs.(summary.basis) .* abs.(summary.weight)
    summary.eff_ratio_item_slope = summary.ratio_item_slope .* abs.(summary.basis) .* abs.(summary.weight)
    # subject ratios are the same in every condition, so they come from config
    summary.eff_ratio_subj_int = config.ratio_subj_int .* abs.(summary.basis) .* abs.(summary.weight)
    summary.eff_ratio_subj_slope = config.ratio_subj_slope .* abs.(summary.basis) .* abs.(summary.weight)

    return sort!(summary, [:design, :model, :ratio_item_int, :ratio_item_slope, :channel, :time])
end

# One row per condition × analysis: share of datasets with at least one significant time point.
# Bonferroni: p < alpha / number of tests per dataset (1a: 19 time points).
# TODO Later Problem: add fw_tfce.
function summarize_familywise(raw, config)

    # one row per dataset × analysis
    per_dataset_rows = NamedTuple[]
    for group in groupby(raw, [:design, :ratio_item_int, :ratio_item_slope, :model, :rep])
        # g = all time points (1b: channels × time points) of one dataset and one analysis
        n_tests = nrow(group)
        push!(per_dataset_rows, (;
            design = group.design[1],
            ratio_item_int = group.ratio_item_int[1],
            ratio_item_slope = group.ratio_item_slope[1],
            model = group.model[1],
            rep = group.rep[1],
            # check for at least one p < .05
            any_uncorrected = any(group.p_main .< config.alpha), 
             # at least one p < .05 / n_tests; n_test = n_timepoints (x channels [for goal 1b])
            any_bonferroni = any(group.p_main .< config.alpha / n_tests),
        ))
    end
    per_dataset = DataFrame(per_dataset_rows)

    # additionally grouped by condition × analysis
    per_cond_analysis_rows = NamedTuple[]
    for group in groupby(per_dataset, [:design, :ratio_item_int, :ratio_item_slope, :model])
        # g = all datasets (e.g. 200) of one condition and one analysis
        push!(per_cond_analysis_rows, (;
            design =group.design[1],
            ratio_item_int =group.ratio_item_int[1],
            ratio_item_slope =group.ratio_item_slope[1],
            model =group.model[1],
            n_rep = nrow(group),
            fw_uncorrected = mean(group.any_uncorrected),   # share of datasets with ≥ 1 false positive
            fw_bonferroni = mean(group.any_bonferroni),
        ))
    end
    summary = DataFrame(per_cond_analysis_rows)

    return sort!(summary, [:design, :model, :ratio_item_int, :ratio_item_slope])
    end