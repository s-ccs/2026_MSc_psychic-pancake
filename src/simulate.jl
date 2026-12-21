# Step 6 of the pipeline: simulate one dataset.
# Planned functions:
#   simulate_dataset(rng, design_object, component, config)
#       UnfoldSim.simulate with UniformOnset (no overlap), PinkNoise(noiselevel = sd_residual), return_epoched = true
#       returns data (channels × time points × trials) and events
