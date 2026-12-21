# Steps 7 and 9 of the pipeline: fit all LMMs and run F1.
# Planned functions:
#   fit_all_models(data, events, design, config)   full and null UnfoldModel per model, one LMM per channel × time point
#   t_test(data, events, design, config)            F1: mean per subject × condition, paired t-test per channel × time point

function fit_all_models(data, events, design, config)
    fitted_models = []
	for model in config.models
		if !(design in model.designs)
			continue
		end
		
		# full model: with condition
		# `do`...`end` packt alles dazwischenstehende in eine funktion; 
		# NullLogger sorgt dafür dass keine Warnungen zu singulären fits angezeigt werden um die Ausgabe nicht zu überfüllen
		fitted_full = with_logger(NullLogger()) do
			fit(UnfoldModel, 
				[Any => (model.full, config.times)], 
				events, data;
				contrasts = coding(levels_for(design, config)), 
				show_progress = false
			   )
		end
		
		# null model: same random effects, without condition
		fitted_null = with_logger(NullLogger()) do
			fit(
				UnfoldModel, 
				[Any => (model.null, config.times)], 
				events, 
				data;
				contrasts = coding(levels_for(design, config)), 
				show_progress = false
			)
		end

        push!(fitted_models, (; model = model.name, fitted_full = fitted_full, fitted_null = fitted_null))
	end

	return fitted_models
end


function t_test(data, events, design, config)
    # condition levels of this design; levels[1] gets −0.5, levels[2] gets +0.5 in the LMMs
    levels = levels_for(design, config)
    res = []

    # data has the shape channels × time points × trials
    # For every channel × time point: average the trials per subject × condition,
    for ch in 1:size(data, 1)
        for t in 1:config.n_timepoints
            # one row per trial: subject and condition from `events`, amplitude at this channel and time point
            # (row k of `events` belongs to trial k of `data`, because UnfoldSim sorts both by subject)
            df_t = DataFrame(:subject => events[!, :subject],
                             :condition => events[!, :condition],
                             :amplitude => data[ch, t, :])

            grouped = groupby(df_t, [:subject, :condition])
            means = combine(grouped, :amplitude => mean => :amplitude)

            # wide format: one row per subject, one column per condition
            pivot = unstack(means, :subject, :condition, :amplitude)
            # unstack allows missing values; every subject has both conditions, so turn them into plain Float64 columns
            disallowmissing!(pivot)

            # paired t-test
            test = OneSampleTTest(pivot[!, levels[2]], pivot[!, levels[1]])

            # xbar = mean difference over subjects, stderr = its standard error
            push!(res, (; model = "F1", channel = ch, time = config.times[t],
                          estimate = test.xbar, se = test.stderr, p_t = pvalue(test)))
        end
    end

    return DataFrame(res)
end