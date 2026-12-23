# Step 6: simulate one dataset (no overlap, pink noise, epoched; data = channels × time points × trials).
# Functions: simulate_dataset

function simulate_dataset(rng, design_object, component, config)
	# gap between two onsets = offset + random 0…width samples; offset > epoch length → no overlap
	onset = UniformOnset(; offset = config.n_timepoints + config.onset_gap, width = config.onset_width)
	data, events = UnfoldSim.simulate(rng, design_object, component, onset,
		PinkNoise(; noiselevel = config.sd_residual); return_epoched = true)
	# data format: time points × trials × subjects
	# but we need channels × time points × trials after oneanother
	data = reshape(data, 1, size(data, 1), :)
	return data, events
end