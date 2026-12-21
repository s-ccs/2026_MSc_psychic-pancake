# TFCE run: one call analyses one condition with permutations and TFCE and writes one raw file.
# Usage: same arguments as rq1_run.jl
# Output: results/rq1/<run>/raw_tfce/<file_name>.arrow

include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
