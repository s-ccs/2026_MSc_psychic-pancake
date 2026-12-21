# Step 3 of the pipeline: make the design.
# Planned functions:
#   coding(levels)                    ±0.5 coding via HypothesisCoding([-1 1])
#   make_design(design, config)       MultiSubjectDesign for "A" (items_between) or "B" (both_within), shuffled trial order
#   Base.size(::MultiSubjectDesign)   fix for UnfoldSim 0.5.1: Design B has 2 × n_items trials per subject
