# Raw results to measures.
# Usage: julia --project scripts/rq1_summarise.jl <dev|final>
# Output: results/rq1/<run>/summary/summary_per_time.csv, summary_familywise.csv

include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
