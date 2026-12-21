# Step 3: make the design.
# functions:
#   coding(levels)                    ±0.5 coding via HypothesisCoding([-1 1])
#   make_design(design, config)       MultiSubjectDesign for "A" (items_between) or "B" (both_within), shuffled trial order
#   Base.size(::MultiSubjectDesign)   fix for UnfoldSim 0.5.1: Design B has 2 × n_items trials per subject

coding(levels) = Dict(:condition => HypothesisCoding([-1 1]; levels = levels, labels = ["difference"]))

function levels_for(design, config)
    if design == "A"
        return config.levels_A
    elseif design == "B"
        return config.levels_B
    else
        error("Unknown design: $design")
    end
end


function make_design(design, config)
    if design == "A"
        return MultiSubjectDesign(; n_subjects = config.n_subjects, n_items = config.n_items,
        items_between = Dict(:condition => config.levels_A), event_order_function = shuffle) # conditions design A
    elseif design == "B"
        return MultiSubjectDesign(; n_subjects = config.n_subjects, n_items = config.n_items, both_within = Dict(:condition => config.levels_B), event_order_function = shuffle) # conditions design B
    else
        error("Unknown design: $design")
    end
end

# from Claude: 
# Fix for a bug in UnfoldSim 0.5.1 (src/design.jl in UnfoldSim):
#   UnfoldSim defines size(::MultiSubjectDesign) = (n_items, n_subjects),
#   i.e. it assumes that every subject sees every item exactly once.
#   simulate() uses size() to know how many trials there are
#   (one onset per trial, shape of the output array).
#   - Design A (items_between): each subject sees each item once
#     -> n_items = 36 trials per subject -> UnfoldSim is correct.
#   - Design B (both_within): each subject sees each item in both conditions
#     -> 2 x n_items = 72 trials per subject, but UnfoldSim still reports 36
#     -> simulate() stops with a DimensionMismatch.
# The fix counts the trials instead of assuming them:
#   rows of the trial table ÷ n_subjects = trials per subject.
#   Expected: size(Design A) = (36, 20), size(Design B) = (72, 20).
# StableRNG(1) is only needed because generate_events shuffles the trial order.
#   The order does not matter for counting, and this RNG is separate from the
#   one that simulates the data, so the simulated data are not affected.
# This replaces UnfoldSim's own method for all MultiSubjectDesigns.
#   It can stay even after UnfoldSim fixes the bug, because it still counts correctly.
Base.size(d::MultiSubjectDesign) =
	(nrow(UnfoldSim.generate_events(StableRNG(1), d)) ÷ d.n_subjects, d.n_subjects)