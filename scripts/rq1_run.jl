# Main run: one call simulates and analyses one condition and writes one raw file.
# Usage: julia --project scripts/rq1_run.jl <dev|final> A <ratio_item_int>
#        julia --project scripts/rq1_run.jl <dev|final> B <ratio_item_int> <ratio_item_slope>
# Output: results/rq1/<run>/raw/<file_name>.arrow

include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
