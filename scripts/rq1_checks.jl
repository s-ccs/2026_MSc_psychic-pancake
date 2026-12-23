# Checks before the main run (SD recovery, null check at ratio 0, runtime) - not implemented yet.
# Usage: julia --project scripts/rq1_checks.jl
# Output: results/rq1/checks/, plots/rq1/checks/

include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
