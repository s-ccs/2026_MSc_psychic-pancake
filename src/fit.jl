# Steps 7 and 9 of the pipeline: fit all LMMs and run F1.
# Planned functions:
#   fit_all_models(data, events, design, config)   full and null UnfoldModel per model, one LMM per channel × time point
#   t_test(data, events, design, config)            F1: mean per subject × condition, paired t-test per channel × time point
