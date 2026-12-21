# Step 5 of the pipeline: make the component.
# Planned functions:
#   make_component(design, ratio_item_int, ratio_item_slope, config)
#       MixedModelComponent with beta = [0, 0], ±0.5 coding, σs = ratios × sd_residual (A: item intercept only)
#       Goal 1b: wrapped in a MultichannelComponent with the HArtMuT projection normalised to max |weight| = 1
