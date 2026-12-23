# Entry point: loads all packages, config and src functions for RQ1 (plot packages only in plot/check scripts).
# Every script starts with: include(joinpath(@__DIR__, "..", "src", "rq1.jl"))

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
