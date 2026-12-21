# Loads all packages, settings and functions for RQ1.
# Every script starts with: include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
# Plot packages (CairoMakie, UnfoldMakie) are loaded only in the plot and check scripts, to keep server runs light.

using UnfoldSim
using Unfold, UnfoldMixedModels
using UnfoldStats, MixedModelsPermutations, ClusterDepth
using ThresholdFreeClusterEnhancement
using MixedModels
using StatsModels, DataFrames, Distributions, HypothesisTests
using Statistics, Random, StableRNGs, Logging
using Arrow, CSV

include("config.jl")
include("design.jl")
include("component.jl")
include("simulate.jl")
include("fit.jl")
include("stats.jl")
include("tfce.jl")
include("montecarlo.jl")
include("summarize.jl")
