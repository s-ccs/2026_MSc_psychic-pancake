# Step 3 of the pipeline: make the design.
# Planned functions:
#   coding(levels)                    ±0.5 coding via HypothesisCoding([-1 1])
#   make_design(design, config)       MultiSubjectDesign for "A" (items_between) or "B" (both_within), shuffled trial order
#   Base.size(::MultiSubjectDesign)   fix for UnfoldSim 0.5.1: Design B has 2 × n_items trials per subject

coding(levels) = Dict(:condition => HypothesisCoding([-1 1]; levels = levels, labels = ["difference"]))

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


# #TODO schau nochmal an:
# bug fix: number of trials per subject = rows of the trial table / number of subjects
Base.size(d::MultiSubjectDesign) =
	(nrow(UnfoldSim.generate_events(StableRNG(1), d)) ÷ d.n_subjects, d.n_subjects)