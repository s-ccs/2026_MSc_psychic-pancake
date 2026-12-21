# Steps 2, 11 and 12 of the pipeline: condition table, loop over datasets, raw files.
# Functions:
#   build_conditions(config)                      one row per condition (A: 9, B: 9 × 9 = 81 → 90; 27 with tfce = true)
#   run_condition(condition, run, config; n_rep)  loop over datasets, one row per analysis × channel × time point
#   write_raw(rows, condition, run, config)       write results/rq1/<run>/raw/<file_name> as Arrow

# Build the table of simulation conditions
# Design A: vary item intercept; all conds also run with TFCE.
# Design B: item intercept × item slope (full grid); TFCE only for the intercepts specified in config.tfce_ratios_item_int_B.
function build_conditions(config)
	rows = NamedTuple[]

	# Design A: 9 conditions
	for ratio_int in config.ratio_grid
		push!(rows, (; design = "A",
			ratio_item_int = ratio_int,
			ratio_item_slope = 0.0,
			ratio_subj_int = config.ratio_subj_int,
			ratio_subj_slope = config.ratio_subj_slope,
			n_subjects = config.n_subjects,
			n_items = config.n_items,
			tfce = true,
			file_name = "A_int-$(ratio_int).arrow"))
	end

	# Design B: 9 × 9 = 81 conditions
	for ratio_int in config.ratio_grid, ratio_slope in config.ratio_grid
		push!(rows, (; design = "B",
			ratio_item_int = ratio_int,
			ratio_item_slope = ratio_slope,
			ratio_subj_int = config.ratio_subj_int,
			ratio_subj_slope = config.ratio_subj_slope,
			n_subjects = config.n_subjects,
			n_items = config.n_items,
			tfce = ratio_int in config.tfce_ratios_item_int_B,
			file_name = "B_int-$(ratio_int)_slope-$(ratio_slope).arrow"))
	end

	table = DataFrame(rows)
	insertcols!(table, 1, :condition_id => 1:nrow(table))
	return table
end

# Runs all datasets of one condition (one row of build_conditions).
function run_condition(condition, run, config; n_rep = config.n_rep[Symbol(run)])
	design_object = make_design(condition.design, config)
	component = make_component(condition.design, condition.ratio_item_int, condition.ratio_item_slope, config)

	# basis value per time point; KeyError (loud) if a time point does not match config.times
	basis_of = Dict(zip(config.times, config.basis))

	rows = DataFrame[]
	for rep in 1:n_rep
		# same seed for dataset `rep` in every condition (common random numbers)
		seed = config.master_seed + rep
		data, events = simulate_dataset(StableRNG(seed), design_object, component, config)

		# LMMs: fit full and null model per model, then statistics per model
		fits = fit_all_models(data, events, condition.design, config)
		lmm_rows = [stats(f.fitted_full, f.fitted_null, data, f.model) for f in fits]

		# F1: paired t-test per channel × time point
		f1_rows = t_test(data, events, condition.design, config)

		# cols = :union: columns that an analysis does not have (e.g. p_t for LMMs, p_lrt for F1) become missing
		result = vcat(lmm_rows..., f1_rows; cols = :union)
		result[!, :rep] .= rep
		result[!, :seed] .= seed
		push!(rows, result)
	end

	result = vcat(rows...; cols = :union)

	# condition columns
	result[!, :design] .= condition.design
	result[!, :ratio_item_int] .= condition.ratio_item_int
	result[!, :ratio_item_slope] .= condition.ratio_item_slope

	# Goal 1a: one channel with weight 1.0 (Goal 1b: HArtMuT weight per channel)
	result[!, :weight] .= 1.0
	result[!, :basis] = [basis_of[t] for t in result.time]

	# column order as in rq1_plan.md: condition, model specs, then all remaining columns
	select!(result, :design, :ratio_item_int, :ratio_item_slope, :rep, :seed,
		:model, :channel, :weight, :time, :basis, :)
	return result
end

# Writes the rows of one condition to results/rq1/<run>/raw/<file_name>; returns the path.
# TODO Later Problem: TFCE results go to raw_tfce/ instead of raw/.
function write_raw(rows, condition, run, config)
	if !(string(run) in ("dev", "final")) 
        error("Unknown run: $run. Expected \"dev\" or \"final\".")
    end
	folder = joinpath(config.results_dir, string(run), "raw")
	mkpath(folder)
	path = joinpath(folder, condition.file_name)
	Arrow.write(path, rows)
	return path
end