# Plot functions for RQ1 (Plots 1, 3, 4, 5); not included in rq1.jl, load after `using CairoMakie, UnfoldMakie`.
# Functions: plot_over_time, plot_peak_vs_ratio, plot_effective_ratio, plot_familywise
# Helpers: _add_reference!, _make_model_line!, _add_effective_ratio_row!

# CONSTANTS
#------------------------------------------------------------------------------------
# colours and markers per analysis (same as in rq1_plan/make_example_plots.py)
const MODEL_ORDER = ["M1", "M2", "M3", "M4", "M5", "F1"]

# color palette for visually impaired ppl (Okabe-Ito)
const MODEL_COLORS = Dict(
    "M1" => "#56B4E9", # Sky Blue (plotted less frequently)
    "M2" => "#E69F00", # Orange/Gold (plotted less frequently)
    "M3" => "#009E73", # Bluish Green (main model 3)
    "M4" => "#0072B2", # Blue (main model 1 - very high contrast)
    "M5" => "#D55E00", # Vermilion/Orange-Red (main model 2 - strong contrast to blue)
    "F1" => "#CC79A7"  # Reddish Purple (main model 4)
)

const MODEL_MARKERS = Dict(
    "M1" => :circle, 
    "M2" => :rect, 
    "M3" => :diamond,
    "M4" => :utriangle, 
    "M5" => :dtriangle, 
    "F1" => :xcross
)

# HELPERS
#------------------------------------------------------------------------------------
# grey band = mc_se around alpha; dashed line = alpha
# ! = convention for in-place variable manipulation
function _add_reference!(ax, mc_se, alpha; band = true)
    if band
        # add grey band if `band=true`
        hspan!(ax, mc_se[1], mc_se[2]; color = (:gray, 0.25))
    end
    # add grey dashed line in dark grey
    hlines!(ax, [alpha]; color = :gray40, linestyle = :dash)
end

# one line per analysis; x and y are column names, e.g. :ratio_item_int and :type1_rate
function _make_model_line!(ax, data, x, y; ci = false)
    for m in MODEL_ORDER
        if first(data.design) == "A" && m == "M5" # all rows of data belong to one design
            continue # M5 is not in Design A -> skip
        end
        # filter that data from only the chosen model and sort by he measures -> x to be plotted
        d = sort(filter(row -> row.model == m, data), x)
        if ci
            # error bars from ci
            rangebars!(ax, d[:, x], d.ci_low, d.ci_high;
                color = (MODEL_COLORS[m], 0.6), whiskerwidth = 6)
        end
        # plot the lines
        scatterlines!(ax, d[:, x], d[:, y];
            color = MODEL_COLORS[m], marker = MODEL_MARKERS[m], markersize = 9, label = m)
    end
end

# for function plot_effective_ratio():
# get all necessary all time points × all ratios of that mode
# returns the axes of the row
function _add_effective_ratio_row!(; fig, figure_row, data, design, x, x_label, mc_se, config)
    row_axes = Axis[]
    column = 0
    for m in MODEL_ORDER
        if design == "A" && m == "M5"
            continue # M5 is not in Design A -> skip
        end
        d = filter(row -> row.model == m, data)
        column += 1 # next free panel column (no gap where M5 is skipped)

        if column == 1
            ylabel = "Type I error rate"
        else 
            ylabel = ""
        end

        ax = Axis(fig[figure_row, column], title = "Design $design | Model $m", xlabel = x_label,
            ylabel = ylabel)

        _add_reference!(ax, mc_se, config.alpha)

        # colour = effective subject slope (0.25 × |basis(t)|), not shown on the x-axis
        scatter!(ax, 
                    d[:, x], 
                    d.type1_rate; color = d.eff_ratio_subj_slope,
                    colormap = :viridis, 
                    colorrange = (0, config.ratio_subj_slope),
                    marker = MODEL_MARKERS[m], 
                    markersize = 8, 
                    strokecolor = :white, 
                    strokewidth = 0.5
                    )
        push!(row_axes, ax)
    end
    return row_axes
end

# PLOTS (each function returns a Figure)
#------------------------------------------------------------------------------------

# Type I error at the N400 peak x ratio
"""
Type I error rate at the N400 peak against the item ratio, one line per model.

Arguments
- `per_time`: from `summary_per_time.csv`, requiered columns = [`design`, `model`, `time`, `ratio_item_int`, `ratio_item_slope`, `type1_rate`, (`ci_low`, `ci_high` if `show_ci = true`)]
- `b_item_int`: item intercept ratio
- `mc_se`: Monte Carlo band around alpha
- `subtitle`: second line of the figure title (e.g. number of datasets and run mode)
- `config`: settings from `src/config.jl`
- `show_ci`: draw the 95 % CI as error bars, default = false
"""
function plot_peak_vs_ratio(per_time, b_item_int, mc_se, subtitle, config; show_ci = false)
    # get the values from the peak
    peak_time = config.times[config.peak_timepoint]
    peak_A = filter(row -> row.design == "A" && isapprox(row.time, peak_time), per_time)
    peak_B = filter(row -> row.design == "B" && row.ratio_item_int == b_item_int && isapprox(row.time, peak_time), per_time)

    # build figure
    fig = Figure(size = (1050, 480))
    ax_A = Axis(fig[1, 1], 
                title = "Design A (condition between items)",
                xlabel = "item intercept SD / residual SD",
                ylabel = "Type I error rate at the peak\n(LMM: LRT, F1: t-test)"
                ) #TODO: vlt auch wald p irgendwann?
    ax_B = Axis(fig[1, 2], 
                title = "Design B (condition within items), item intercept: $b_item_int",
                xlabel = "item slope SD / residual SD"
                )

    # monte carlo band
    _add_reference!(ax_A, mc_se, config.alpha)
    _add_reference!(ax_B, mc_se, config.alpha)

    # scatterlines
    _make_model_line!(ax_A, peak_A, :ratio_item_int, :type1_rate; ci = show_ci)
    _make_model_line!(ax_B, peak_B, :ratio_item_slope, :type1_rate; ci = show_ci)

    # same scaling in plot A & B
    linkyaxes!(ax_A, ax_B)
    Legend(fig[1, 3], ax_B, "analysis"; framevisible = false)
    Label(fig[0, :], "Type I error at the N400 peak vs item SD ratio\n$subtitle")
    return fig
end


"""
Type I error rate over time, one panel per ratio and one line per model and one row of plots per design.

Arguments
- `per_time`: from `summary_per_time.csv`, required columns = [`design`, `model`, `time`, `ratio_item_int`, `ratio_item_slope`, `type1_rate`]
- `b_item_int`: item intercept ratio of the Design B panels
- `ratios_A`: item intercept ratios shown as panels in Design A (from `config.plot_settings`)
- `slopes_B`: item slope ratios shown as panels in Design B (from `config.plot_settings`)
- `mc_se`: Monte Carlo band around alpha
- `subtitle`: second line of the figure title (e.g. number of datasets and run mode)
- `config`: settings from `src/config.jl`

#TODO: N400 shape (basis) behind the lines? Discuss with Bene. | CI -> looks messy...?
"""
function plot_over_time(per_time, b_item_int, ratios_A, slopes_B, mc_se, subtitle, config)
    # get the data
    # Design A, one item intercept ratio/panel
    data_A = DataFrame[]
    for ratio_int in ratios_A
        panel_data = filter(row -> row.design == "A" && 
                                    row.ratio_item_int == ratio_int, per_time)
        push!(data_A, panel_data)
    end

    # Design B, fixed item intercept, one item slope ratio/panel
    data_B = DataFrame[]
    for ratio_slope in slopes_B
        panel_data = filter(row -> row.design == "B" &&
                                    row.ratio_item_int == b_item_int &&
                                    row.ratio_item_slope == ratio_slope, per_time)
        push!(data_B, panel_data)
    end

    # size = 380px per graph/column + 150 for legend, 740 = height
    n_columns = max(length(ratios_A), length(slopes_B))
    fig = Figure(size = (380 * n_columns + 150, 740))

    panel_axes = Axis[]

    # for every idx and item ratio in ratios_A...
    for (idx, r) in enumerate(ratios_A)
        if idx == 1
            ylabel = "Type I error rate"
        else 
            ylabel = ""
        end
        ax = Axis(fig[1, idx], 
                    title = "Design A, item intercept $r", 
                    xlabel = "time (s)",
                    ylabel = ylabel)

        # monte carlo band
        _add_reference!(ax, mc_se, config.alpha)

        #scatterline
        _make_model_line!(ax, data_A[idx], :time, :type1_rate)

        push!(panel_axes, ax)
    end

    for (idx, r) in enumerate(slopes_B)
        if idx == 1
            ylabel = "Type I error rate"
        else 
            ylabel = ""
        end
        ax = Axis(fig[2, idx], 
                    title = "Design B, item intercept $b_item_int, item slope $r", 
                    xlabel = "time (s)",
                    ylabel = ylabel)

        # monte carlo band
        _add_reference!(ax, mc_se, config.alpha)

        # scatterline
        _make_model_line!(ax, data_B[idx], :time, :type1_rate)

        push!(panel_axes, ax)
    end

    linkyaxes!(panel_axes...)
    Legend(fig[1:2, n_columns + 1], panel_axes[end], "analysis"; framevisible = false)
    Label(fig[0, :], "Type I error over time\n$subtitle")
    return fig
end

# familywise error (uncorrected, Bonferroni) x ratio
"""
Familywise error rate (share of datasets with at least one significant time point) against the item ratio, one line per model.

Arguments
- `familywise`: from `summary_familywise.csv`, required columns = [`design`, `model`, `ratio_item_int`, `ratio_item_slope`, `fw_uncorrected`, `fw_bonferroni`]
- `b_item_int`: item intercept ratio of the Design B panels
- `mc_se`: Monte Carlo band around alpha (only drawn in the Bonferroni panels)
- `subtitle`: second line of the figure title (e.g. number of datasets and run mode)
- `config`: settings from `src/config.jl`

#TODO: 3. column with TFCE (fw_tfce) but later problem | CI for the familywise rates??
"""
function plot_familywise(familywise, b_item_int, mc_se, subtitle, config)
    # get the data
    fw_A = filter(row -> row.design == "A", familywise)
    fw_B = filter(row -> row.design == "B" && row.ratio_item_int == b_item_int, familywise)

    fig = Figure(size = (1050, 780))
    ax_A_unc = Axis(fig[1, 1], title = "Design A, uncorrected",
        xlabel = "item intercept SD / residual SD", ylabel = "familywise error rate")

    ax_A_bon = Axis(fig[1, 2], title = "Design A, Bonferroni",
        xlabel = "item intercept SD / residual SD")

    ax_B_unc = Axis(fig[2, 1], title = "Design B, uncorrected (item intercept $b_item_int)",
        xlabel = "item slope SD / residual SD", ylabel = "familywise error rate")

    ax_B_bon = Axis(fig[2, 2], title = "Design B, Bonferroni (item intercept $b_item_int)",
        xlabel = "item slope SD / residual SD")

    # monte carlo band only for Bonferroni 
    # the uncorrected rate is not expected to be at around alpha
    _add_reference!(ax_A_unc, mc_se, config.alpha)
    _add_reference!(ax_A_bon, mc_se, config.alpha)
    _add_reference!(ax_B_unc, mc_se, config.alpha)
    _add_reference!(ax_B_bon, mc_se, config.alpha)

    # scatterlines
    _make_model_line!(ax_A_unc, fw_A, :ratio_item_int, :fw_uncorrected)
    _make_model_line!(ax_A_bon, fw_A, :ratio_item_int, :fw_bonferroni)
    _make_model_line!(ax_B_unc, fw_B, :ratio_item_slope, :fw_uncorrected)
    _make_model_line!(ax_B_bon, fw_B, :ratio_item_slope, :fw_bonferroni)

    linkyaxes!(ax_A_unc, ax_A_bon, ax_B_unc, ax_B_bon)
    Legend(fig[1:2, 3], ax_B_bon, "analysis"; framevisible = false)
    Label(fig[0, :], "familywise error: share of datasets with ≥ 1 significant time point\n$subtitle")
    return fig
end

"""
Type I error rate x effective ratio (= ratio × |basis(t)| × |channel weight|) 
-> Effective Ratio: The grid ratio set for a condition (e.g. item intercept ratio 1.0) only holds at the peak if it is scaled to 1. 
    The random effects are multiplied by the N400 shape (basis) at each time point, there != the set ratio.

Arguments
- `per_time`: from `summary_per_time.csv`, 
    required columns = [`design`, `model`, `ratio_item_int`, `eff_ratio_item_int`, `eff_ratio_item_slope`, `type1_rate`]
- `b_item_int`: item intercept ratio of the Design B panels
- `mc_se`: Monte Carlo band around alpha
- `subtitle`: second line of the figure title (e.g. number of datasets and run mode)
- `config`: settings from `src/config.jl`

#TODO: I have DOUBTS
points at effective ratio 0 mix time points without signal and peak time points at ratio 0 (subject slope still there) 
-> colour by |basis| or eff_ratio_subj_slope?
Design B: the effective item intercept also changes with |basis(t)| but is not shown on x
"""
function plot_effective_ratio(per_time, b_item_int, mc_se, subtitle, config)
    # get the data
    data_A = filter(row -> row.design == "A", per_time)
    data_B = filter(row -> row.design == "B" && row.ratio_item_int == b_item_int, per_time)

    fig = Figure(size = (1500, 660))
    axes_A = _add_effective_ratio_row!(
        fig = fig,
        figure_row = 1,
        data = data_A,
        design = "A",
        x = :eff_ratio_item_int,
        x_label = "effective item intercept ratio",
        mc_se = mc_se,
        config = config,
    )
    axes_B = _add_effective_ratio_row!(
        fig = fig,
        figure_row = 2,
        data = data_B,
        design = "B",
        x = :eff_ratio_item_slope,
        x_label = "effective item slope ratio (item intercept $b_item_int)",
        mc_se = mc_se,
        config = config,
    )

    linkyaxes!(axes_A..., axes_B...)
    # colour scale (column 7 is free: A has 5 panels, B has 6)
    Colorbar(fig[1:2, 7]; colormap = :viridis, limits = (0, config.ratio_subj_slope),
        label = "effective subject slope ratio")
    Label(fig[0, :], "Type I error vs effective ratio = ratio × |basis(t)| (all time points × all ratios)\n$subtitle")
    return fig
end