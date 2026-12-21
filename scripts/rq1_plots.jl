# Measures to plots 1–8 (see rq1_plan.md).
# Usage: julia --project scripts/rq1_plots.jl <dev|final>
# Output: plots/rq1/<run>/

include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
using CairoMakie, UnfoldMakie
