# All RQ1 settings as one named tuple `config` (built in a `let` block, passed to every function).

config = let

    # Seed of the whole simulation; dataset `rep` uses StableRNG(master_seed + rep), the same for all ratios and designs
    master_seed = 20261223

    # Number of subjects per dataset (as in the pilot and Bürki et al., 2018)
    n_subjects = 20

    # Number of items per dataset (as in the pilot and Bürki et al., 2018)
    n_items = 36

    # Condition levels in Design A (condition between items: each item belongs to one level)
    levels_A = ["highfrequent", "lowfrequent"]

    # Condition levels in Design B (condition within items: each item appears in both levels)
    levels_B = ["congruent", "incongruent"]

    # Residual SD, used as pink noise level; all other SDs are given as ratios to it
    sd_residual = 1.0

    # Subject intercept SD as ratio to the residual SD (fixed)
    ratio_subj_int = 0.5

    # Subject slope SD as ratio to the residual SD (fixed)
    ratio_subj_slope = 0.25

    # Item SD ratios that are varied; 0 is the baseline, smaller steps up to 0.25 where most literature values lie
    ratio_grid = [0.0, 0.05, 0.1, 0.15, 0.25, 0.35, 0.5, 0.75, 1.0]

    # Item intercept ratios of Design B that also run with TFCE (with all slopes); in Design A all ratios run with TFCE
    tfce_ratios_item_int_B = [0.0, 0.5]

    # Fixed effects [intercept, condition]; no condition effect, so every significant result is a Type I error
    beta = [0.0, 0.0]

    # Sampling rate in Hz (open: is 25 Hz enough?)
    sfreq = 25

    # Number of zeros appended after the N400 (5 at 25 Hz = 200 ms of pure noise)
    n_zeros_after = 5

    # N400 shape from UnfoldSim at this sampling rate, before scaling
    n400_raw = n400(; sfreq)

    # N400 scaled to a peak of −1 and padded with zeros; the item SD ratios hold exactly at the peak
    basis = vcat(n400_raw ./ maximum(abs.(n400_raw)), zeros(n_zeros_after))

    # Number of time points per epoch (19 at 25 Hz)
    n_timepoints = length(basis)

    # Time of each time point in seconds
    times = range(0, step=1 / sfreq, length=n_timepoints)

    # Index of the N400 peak
    peak_timepoint = argmax(abs.(basis))

    # Extra samples between two epochs, so that trials do not overlap (onset offset = n_timepoints + onset_gap)
    onset_gap = 5

    # Random jitter of the onsets in samples (0 to onset_width)
    onset_width = 5

    # Channel setup: "single" for one channel (Goal 1a) or "hartmut" for several channels (Goal 1b)
    channel_mode = "single"

    # HArtMuT source region of the N400 for Goal 1b (open)
    hartmut_source = ""

    # HArtMuT channels used in Goal 1b; `nothing` means all 227 (open)
    hartmut_channels = nothing

    # LMMs: name, designs they are fitted in, full and null formula; random effects in alphabetical order (item before subject)
    models = [
        # M1: subject intercept only; no subject slope, no item effects
        (name="M1", designs=["A", "B"],
            full=@formula(0 ~ 1 + condition + (1 | subject)),
            null=@formula(0 ~ 1 + (1 | subject))),
        # M2: subject intercept and slope; no item effects
        (name="M2", designs=["A", "B"],
            full=@formula(0 ~ 1 + condition + (1 + condition | subject)),
            null=@formula(0 ~ 1 + (1 + condition | subject))),
        # M3: item intercept and subject intercept; no slopes
        (name="M3", designs=["A", "B"],
            full=@formula(0 ~ 1 + condition + (1 | item) + (1 | subject)),
            null=@formula(0 ~ 1 + (1 | item) + (1 | subject))),
        # M4: item intercept, subject intercept and slope; no item slope (true model in Design A)
        (name="M4", designs=["A", "B"],
            full=@formula(0 ~ 1 + condition + (1 | item) + (1 + condition | subject)),
            null=@formula(0 ~ 1 + (1 | item) + (1 + condition | subject))),
        # M5: item intercept and slope, subject intercept and slope; maximal model (true model in Design B)
        (name="M5", designs=["B"],
            full=@formula(0 ~ 1 + condition + (1 + condition | item) + (1 + condition | subject)),
            null=@formula(0 ~ 1 + (1 + condition | item) + (1 + condition | subject))),
    ]
    # Model that matches the simulated random-effects structure in each design
    true_model = Dict("A" => "M4", "B" => "M5")

    # Analyses that run with TFCE in each design (open in B: M2 or M4)
    tfce_analyses = Dict("A" => ["M2", "M4", "F1"], "B" => ["M2", "M5", "F1"])

    # Significance level
    alpha = 0.05

    # Number of datasets per condition in the main run
    n_rep = (dev=1000, final=4000) #TODO: dev=1000 eigentlich, aber fix für morgen jetzt mit 200

    # Number of datasets per condition in the TFCE run
    n_rep_tfce = (dev=100, final=500)

    # Number of permutations per dataset in the TFCE run
    n_permutations = (dev=100, final=500)

    # TFCE extent exponent E (open)
    tfce_E = 1

    # TFCE height exponent H (open)
    tfce_H = 2

    # Folder for all RQ1 results (checks, dev, final)
    results_dir = joinpath(@__DIR__, "..", "results", "rq1")

    # Folder for all RQ1 plots (checks, dev, final)
    plots_dir = joinpath(@__DIR__, "..", "plots", "rq1")

        # ---------- plot settings (scripts/rq1_plots.jl); do not affect the results ----------
    plot_settings = (;
        # Design B: item intercept ratio shown in all B panels (2. arg, when calling the script can optionally overwrite it)
        b_item_int = 0.5,
        # ratios for plot T1E x time
        over_time_ratios_A = [0.0, 0.25, 1.0], # item intercept ratios, Design A
        over_time_slopes_B = [0.0, 0.25, 1.0], #item slope ratios, Design B
        # show the CI
        show_ci = true,
    )

    # Everything above (except n400_raw), bundled into one named tuple
    (; master_seed, n_subjects, n_items, levels_A, levels_B,
        sd_residual, ratio_subj_int, ratio_subj_slope, ratio_grid, tfce_ratios_item_int_B, beta,
        sfreq, n_zeros_after, basis, n_timepoints, times, peak_timepoint, onset_gap, onset_width,
        channel_mode, hartmut_source, hartmut_channels,
        models, true_model, tfce_analyses, alpha,
        n_rep, n_rep_tfce, n_permutations, tfce_E, tfce_H,
        results_dir, plots_dir, plot_settings)
end
