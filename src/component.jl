# Step 5 of the pipeline: make the component.
# Planned functions:
#   make_component(design, ratio_item_int, ratio_item_slope, config)
#       MixedModelComponent with beta = [0, 0], ±0.5 coding, σs = ratios × sd_residual (A: item intercept only)
#       Später PRoblem #TODO Goal 1b: wrapped in a MultichannelComponent with the HArtMuT projection normalised to max |weight| = 1

function make_component(
    design,
    ratio_item_int, 
    ratio_item_slope,
    config
    )

	# Design A has no item slope; Design B always has item intercept AND item slope
	if design == "A"
		if !(isnothing(ratio_item_slope) || ratio_item_slope == 0)
			error("Design A has no item slope (items are between conditions)")
		end
		ratio_item_slope = 0.0
	elseif design == "B"
		if isnothing(ratio_item_slope)
			error("Design B needs ratio_item_slope (random item intercept and slope)")
		end
    else
        error("Unknown design: $design")
	end

	# absolute SDs = ratios * residual-SD
	sd_subject = [config.ratio_subj_int, config.ratio_subj_slope] .* config.sd_residual
	sd_item = [ratio_item_int, ratio_item_slope] .* config.sd_residual

	if design == "A"
		return MixedModelComponent(;
			basis = config.basis,
			formula = @formula(0 ~ 1 + condition + (1 + condition | subject) + (1 | item)), # random subject intercept & slope, random item intercept
			β = config.beta, # [fixed intercept, fixed slope]
			σs = Dict(:subject => sd_subject, :item => sd_item[1:1]), # SDs for subjects and items
			contrasts = coding(config.levels_A), # contrast coding +/- 0.5
		)
    elseif design == "B"
		return MixedModelComponent(;
			basis = config.basis,
			formula = @formula(0 ~ 1 + condition + (1 + condition | subject) + (1 + condition | item)), # random subject intercept & slope, random item intercept & slope
			β = config.beta,
			σs = Dict(:subject => sd_subject, :item => sd_item),
			contrasts = coding(config.levels_B),
		)
	end
end