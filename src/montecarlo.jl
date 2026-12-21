# Steps 2, 11 and 12 of the pipeline: condition table, loop over datasets, raw files.
# Planned functions:
#   build_conditions(config)               table with condition_id, design, ratio_item_int, ratio_item_slope,
#                                          ratio_subj_int, ratio_subj_slope, n_subjects, n_items, tfce, file_name
#   run_condition(condition, run, config)  loop over datasets, collect one row per analysis × channel × time point
#   write_raw(rows, condition, run, config)  write results/rq1/<run>/raw/<file_name> as Arrow
