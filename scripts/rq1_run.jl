# Main run: one call simulates and analyses one condition and writes one raw file.
# Usage: julia --project scripts/rq1_run.jl <dev|final> A <ratio_item_int>
#        julia --project scripts/rq1_run.jl <dev|final> B <ratio_item_int> <ratio_item_slope>
# Output: results/rq1/<run>/raw/<file_name>.arrow

# load all dependencies and set up the environment for rq1
include(joinpath(@__DIR__, "..", "src", "rq1.jl"))

# read command line arguments
run_mode = ARGS[1]  # dev or final
if run_mode in ["dev", "final"]
    n_rep = config.n_rep[Symbol(run_mode)]
else
    error("Invalid run: $run_mode. Must be dev or final.")
end

design = ARGS[2]  # A or B
if design == "A"
    ratio_item_int = parse(Float64, ARGS[3])
    ratio_item_slope = 0.0
elseif design == "B"
    ratio_item_int = parse(Float64, ARGS[3])
    ratio_item_slope = parse(Float64, ARGS[4])
else
    error("Invalid design: $design. Must be A or B.")
end

if design == "A"
    n_args_expected = 3
else
    n_args_expected = 4
end

if length(ARGS) != n_args_expected
    error("Design $design needs $n_args_expected arguments, got $(length(ARGS)). " *
          "Usage: rq1_run.jl <dev|final> A <int>  or  rq1_run.jl <dev|final> B <int> <slope>")
end


# create all possible condition settings and extract the matching condition
# immer wieder neu machen weil ich mir aktuell noch nicht so sicher bin, was die conditions angeht.
# so vermeide ich veraltete dateien und so. Wenn ich finale parameter hab, könnte ich sie auch einfach speichern und laden
# conditions tabelle mit REPL zwischenspeichern: CSV.write(joinpath(config.results_dir, "conditions.csv"), build_conditions(config))
conditions_table = build_conditions(config)

idx = findfirst((conditions_table.design .== design) .&
                (conditions_table.ratio_item_int .== ratio_item_int) .&
                (conditions_table.ratio_item_slope .== ratio_item_slope)
                )

if isnothing(idx)
    error("No condition for design $design, int $ratio_item_int, slope $ratio_item_slope found")
else
    condition = conditions_table[idx, :]
end

# simulate & analyse dataset
path2data = joinpath(config.results_dir, run_mode, "raw", condition.file_name)
if isfile(path2data)
    @info "[STEP: SIMULATE & ANALYSE DATASET]: $(condition.file_name) already exists. Skipping dataset simulation."
else
    @info "[STEP: SIMULATE & ANALYSE DATASET]: Simulate dataset for $(condition.file_name)."
    # start runtime measurement
    run_t_start = time()
    data = run_condition(condition, run_mode, config; n_rep)
    path2data = write_raw(data, condition, run_mode, config)
    @info "[STEP: SIMULATE & ANALYSE DATASET]: Wrote $(nrow(data)) rows to $path2data in $(round(time() - run_t_start; digits = 1)) s"
end