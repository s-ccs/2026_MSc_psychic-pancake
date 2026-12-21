# Checks before the main run: recovery of the SDs over time, null check at ratio 0, runtime per dataset.
# Usage: julia --project scripts/rq1_checks.jl
# Output: results/rq1/checks/, plots/rq1/checks/

include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
