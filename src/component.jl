# Step 5 of the pipeline: make the component.
# Planned functions:
#   make_component(design, ratio_item_int, ratio_item_slope, config)
#       MixedModelComponent with beta = [0, 0], ±0.5 coding, σs = ratios × sd_residual (A: item intercept only)
#       Später PRoblem #TODO Goal 1b: wrapped in a MultichannelComponent with the HArtMuT projection normalised to max |weight| = 1
#       Das HArtMuT-Kopfmodell zu laden kostet Zeit, und das soll nicht bei jedem der tausenden Datensätze passieren. 
#       Bei 1b wird make_component deshalb wahrscheinlich ein zusätzliches Argument bekommen, nämlich die fertige Projektion, die du einmal am Anfang berechnest. Die Signatur ändert sich dann ohnehin.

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

    if config.channel_mode == "single"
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
    elseif config.channel_mode == "hartmut"
         # TODO Goal 1b – the first draft below does not work yet:
        #   1. load_hartmut_projection does not exist (neither in UnfoldSim 0.5.1 nor in src/).
        #      UnfoldSim has headmodel(), closest_src(head, label) and magnitude(head) for this.
        #   2. UnfoldSim expects MultichannelComponent(component, projection): component first,
        #      projection = Vector with one weight per channel (not a matrix).
        #      Alternative: MultichannelComponent(component, headmodel => "source label"),
        #      but then the max |weight| = 1 normalisation has to be done separately.
        #   3. Infinite recursion: the inner make_component call gets the same config
        #      (channel_mode = "hartmut"), lands in this branch again, and so on
        #      -> StackOverflowError. Build the single-channel component directly instead.
        #   4. Load the head model only once per run (not per dataset), and probably pass
        #      the finished projection as an extra argument to make_component.
        #   Open in config.jl: hartmut_source, hartmut_channels.
        #
        # hartmut_proj = load_hartmut_projection(config.hartmut_channels)
        # hartmut_proj ./= maximum(abs.(hartmut_proj))
        # return MultichannelComponent(hartmut_proj, make_component(design, ratio_item_int, ratio_item_slope, config))
        # load HArtMuT projection matrix (channels × components)
        hartmut_proj = load_hartmut_projection(config.hartmut_channels)
        # normalise to max |weight| = 1
        hartmut_proj ./= maximum(abs.(hartmut_proj))
        # wrap the component in a MultichannelComponent with the HArtMuT projection
        return MultichannelComponent(hartmut_proj, make_component(design, ratio_item_int, ratio_item_slope, config))
    else
        error("Unknown channel_mode: $(config.channel_mode). Use \"single\" or \"hartmut\".")
    end
end