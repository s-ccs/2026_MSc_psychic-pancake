# Raw results -> summary tables (functions in src/summarize.jl).
# Usage: julia --project scripts/rq1_summarize.jl <dev|final>
# Output: results/rq1/<run>/summary/summary_per_time.csv, summary_familywise.csv

include(joinpath(@__DIR__, "..", "src", "rq1.jl"))

# read command line arguments
run_mode = ARGS[1]  # dev or final
if !(run_mode in ["dev", "final"])
    error("Invalid run: $run_mode. Must be dev or final.")
end

raw = load_raw(run_mode, config)
summary_folder = joinpath(config.results_dir, run_mode, "summary")

summary_per_time = summarize_per_time(raw, config)
summary_familywise = summarize_familywise(raw, config)

CSV.write(joinpath(summary_folder, "summary_per_time.csv"), summary_per_time )
CSV.write(joinpath(summary_folder, "summary_familywise.csv"), summary_familywise)

@info "Wrote summaries for $(nrow(raw)) raw rows to $summary_folder"