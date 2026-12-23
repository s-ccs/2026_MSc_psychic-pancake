# Summary tables -> plots (functions in src/plots.jl, settings in config.plot_settings).
# Usage: julia --project scripts/rq1_plots.jl <dev|final> [b_item_int]
# Output: plots/rq1/<run>/*.png
# TODO: more plots?

using CairoMakie, UnfoldMakie
include(joinpath(@__DIR__, "..", "src", "rq1.jl"))
include(joinpath(@__DIR__, "..", "src", "plots.jl"))

# read command line arguments
run_mode = ARGS[1]  # dev or final
if !(run_mode in ["dev", "final"])
    error("Invalid run: $run_mode. Must be dev or final.")
end

# optional arg: item intercept ratio shown in all Design B panels
if length(ARGS) >= 2
    b_item_int = parse(Float64, ARGS[2])
else
    b_item_int = config.plot_settings.b_item_int   # default
end

# filepaths to summary tables
summary_folder = joinpath(config.results_dir, run_mode, "summary")
per_time = CSV.read(joinpath(summary_folder, "summary_per_time.csv"), DataFrame)
familywise = CSV.read(joinpath(summary_folder, "summary_familywise.csv"), DataFrame)

# path where to save the plots
plot_folder = joinpath(config.plots_dir, run_mode)
mkpath(plot_folder)

# SETUP:
#------------------------------------------------------------------------------------
# not all possible ratios and other options should be plottet, it's just tooo much. 
# Specify in the config file
plot1_ratios_A = config.plot_settings.over_time_ratios_A
plot1_slopes_B = config.plot_settings.over_time_slopes_B
show_ci = config.plot_settings.show_ci

# monte carlo standard error around the accepted Type-I-Error rate ( alpha = 0.05)
n_rep = first(per_time.n_rep)
mc_se = quantile(Binomial(n_rep, config.alpha), [0.025, 0.975]) ./ n_rep

subtitle = "$n_rep datasets per condition | run: $run_mode"

# PLOTS: draw and save
#------------------------------------------------------------------------------------
save(joinpath(plot_folder, "peak_vs_ratio.png"),
    plot_peak_vs_ratio(per_time, b_item_int, mc_se, subtitle, config; show_ci); px_per_unit = 2)
save(joinpath(plot_folder, "type1_over_time.png"),
    plot_over_time(per_time, b_item_int, plot1_ratios_A, plot1_slopes_B, mc_se, subtitle, config); px_per_unit = 2)
save(joinpath(plot_folder, "familywise.png"),
    plot_familywise(familywise, b_item_int, mc_se, subtitle, config); px_per_unit = 2)
save(joinpath(plot_folder, "effective_ratio.png"),
    plot_effective_ratio(per_time, b_item_int, mc_se, subtitle, config); px_per_unit = 2)

@info "Wrote plots to $plot_folder"