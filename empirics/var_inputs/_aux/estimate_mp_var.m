function [IS_1, IS_2, model_info] = estimate_mp_var(cfg, opts)

% Adapted from the McKay-Wolf monetary-policy VAR replication workflow.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: estimate one thesis monetary-policy VAR used to span feasible
% counterfactual policy paths.
% Inputs: thesis config and optional overrides for the shock pair and VAR
% settings.
% Outputs: two shock-specific IRF objects plus model diagnostics.
% McKay-Wolf implementation link: thesis counterpart to the MP VAR stage,
% adapted to the thesis macro variables and shock menu.
% Economic interpretation: the two identified MP shocks define a finite
% empirical policy span. The counterfactual can only use linear combinations
% of these estimated transmission patterns; it is not a complete model of
% every possible central-bank instrument path.

if nargin < 1 || numel(fieldnames(cfg)) == 0
    cfg = startup_thesis();
end
if nargin < 2 || numel(fieldnames(opts)) == 0
    opts = struct();
end

% Merge any user overrides with the fixed thesis defaults for this MP VAR.
opts = fill_default_opts(cfg, opts);

% Read the frozen runtime CSV once through the shared validator so every
% baseline entrypoint uses the same parsing and transformation logic.
required_columns = unique([{'date', 'rgdp_bea', 'gdpdef_bea'}, ...
    {opts.lpcom_field, opts.instrument_field, opts.shock_1_field, opts.shock_2_field}], 'stable');
data = load_thesis_data(opts.datafile, struct( ...
    'required_columns', {required_columns}, ...
    'sample_start', opts.sample_start, ...
    'sample_end', opts.sample_end, ...
    'contract_name', opts.model_label));
data_table = data.table;
date = data.date;
activity = data.rgdp_growth;
infl = data.infl_gdpdef;

% Pull the policy shocks, commodity control, and instrument by name so the
% same function can serve the baseline, appendix, and post-ZLB extension.
lpcom = read_required_series(data_table, opts.lpcom_field);
instrument = read_required_series(data_table, opts.instrument_field);
shock_1 = read_required_series(data_table, opts.shock_1_field);
shock_2 = read_required_series(data_table, opts.shock_2_field);

% Stack the recursive VAR in the exact ordering used for identification:
% shock 1, activity, inflation, commodity prices, shock 2, instrument.
% This ordering is the empirical design choice that maps the selected shock
% measures into policy transmission IRFs used by the McKay-Wolf projection.
vardata_full = [shock_1 activity infl lpcom shock_2 instrument];
sample_info = fixed_sample_info(date, opts.sample_start, opts.sample_end, opts.model_label);
sample_idx = sample_info.sample_idx;
vardata = vardata_full(sample_idx, :);

nonshock_cols = [2 3 4 6];
% The thesis never imputes macro variables or the instrument inside the
% fixed sample; only the two policy-shock series are allowed to be missing.
if any(isnan(vardata(:, nonshock_cols)), 'all')
    error(['%s contains missing values in non-shock series within the fixed sample. ', ...
        'Only policy-shock columns may be zero-filled after subsetting.'], opts.model_label);
end

zero_fill_cols = [1 5];
zero_fill_counts = sum(isnan(vardata(:, zero_fill_cols)), 1);
% Following McKay-Wolf's empirical approximation, only the policy-shock
% series are zero-filled after the fixed sample is chosen.
vardata(:, zero_fill_cols) = fillmissing(vardata(:, zero_fill_cols), 'constant', 0);

series_names = {opts.shock_1_label, 'Real GDP Growth', 'Inflation', 'Commodity Prices', opts.shock_2_label, opts.instrument_label};
% Estimate the reduced-form VAR once and then extract the two identified
% shock IRFs from the full recursive IRF block.
[IS_full, model_info] = estimate_cholesky_var(vardata, opts.n_lags, opts.constant, opts.IRF_hor, opts.n_draws, [1 5]);

IS_1 = struct();
IS_1.IRF = squeeze(IS_full.IRF(:, [2 3 6], 1, :));
IS_1.IRF_lb = squeeze(IS_full.IRF_lb(:, [2 3 6], 1));
IS_1.IRF_ub = squeeze(IS_full.IRF_ub(:, [2 3 6], 1));
IS_1.IRF_med = squeeze(IS_full.IRF_med(:, [2 3 6], 1));
IS_1.IRF_OLS = squeeze(IS_full.IRF_OLS(:, [2 3 6], 1));

IS_2 = struct();
IS_2.IRF = squeeze(IS_full.IRF(:, [2 3 6], 2, :));
IS_2.IRF_lb = squeeze(IS_full.IRF_lb(:, [2 3 6], 2));
IS_2.IRF_ub = squeeze(IS_full.IRF_ub(:, [2 3 6], 2));
IS_2.IRF_med = squeeze(IS_full.IRF_med(:, [2 3 6], 2));
IS_2.IRF_OLS = squeeze(IS_full.IRF_OLS(:, [2 3 6], 2));

% Copy all sample and specification metadata into both shock objects so
% later scripts can explain exactly what was estimated.
meta_fields = struct();
meta_fields.shock_1_field = opts.shock_1_field;
meta_fields.shock_2_field = opts.shock_2_field;
meta_fields.shock_1_label = opts.shock_1_label;
meta_fields.shock_2_label = opts.shock_2_label;
meta_fields.figure_title = opts.figure_title;
meta_fields.row_order = opts.row_order;
meta_fields.activity_var_spec = 'rgdp_bea_growth';
meta_fields.inflation_source = 'gdpdef_bea';
meta_fields.instrument_field = opts.instrument_field;
meta_fields.instrument_label = opts.instrument_label;
meta_fields.lpcom_field = opts.lpcom_field;
meta_fields.lpcom_source = opts.lpcom_source;
meta_fields.sample_start_requested = sample_info.requested_start;
meta_fields.sample_end_requested = sample_info.requested_end;
meta_fields.sample_start_effective = sample_info.effective_start;
meta_fields.sample_end_effective = sample_info.effective_end;
meta_fields.sample_alignment_method = 'fixed_window_zero_fill_mckay_wolf_style';
meta_fields.missing_value_treatment = 'zero_fill_after_subsetting';
meta_fields.zero_filled_shock_1_obs = zero_fill_counts(1);
meta_fields.zero_filled_shock_2_obs = zero_fill_counts(2);
meta_fields.series_names = series_names;
meta_fields.n_lags = opts.n_lags;
meta_fields.IRF_hor = opts.IRF_hor;
meta_fields.n_draws = opts.n_draws;
meta_fields.constant = opts.constant;

[bridge_intercept, bridge_slope, bridge_corr] = infer_lpcom_bridge(data_table);
meta_fields.lpcom_bridge_intercept = bridge_intercept;
meta_fields.lpcom_bridge_slope = bridge_slope;
meta_fields.lpcom_bridge_corr = bridge_corr;

meta_names = fieldnames(meta_fields);
% Attach the same metadata block to both shocks because the VAR settings
% are shared; only the identified shock column differs.
for i_field = 1:numel(meta_names)
    field_name = meta_names{i_field};
    IS_1.(field_name) = meta_fields.(field_name);
    IS_2.(field_name) = meta_fields.(field_name);
end
IS_1.shock_label = opts.shock_1_label;
IS_2.shock_label = opts.shock_2_label;

% Preserve baseline-compatible field names for downstream table logic.
if strcmp(opts.shock_1_field, 'mp1_tc') && strcmp(opts.shock_2_field, 'rr_3')
    IS_1.zero_filled_gk_obs = zero_fill_counts(1);
    IS_1.zero_filled_rr_obs = zero_fill_counts(2);
    IS_2.zero_filled_gk_obs = zero_fill_counts(1);
    IS_2.zero_filled_rr_obs = zero_fill_counts(2);
end

% Keep the fuller model_info object for diagnostics and later robustness
% checks that need the underlying sample block, not just the IRFs.
model_info.series_names = series_names;
model_info.sample_info = sample_info;
model_info.activity = activity(sample_info.sample_idx);
model_info.infl = infl(sample_info.sample_idx);
model_info.instrument = instrument(sample_info.sample_idx);
model_info.lpcom = lpcom(sample_info.sample_idx);
model_info.(opts.shock_1_field) = shock_1(sample_info.sample_idx);
model_info.(opts.shock_2_field) = shock_2(sample_info.sample_idx);
model_info.date = date(sample_info.sample_idx);
model_info.activity_label = 'Real GDP Growth';
model_info.inflation_source = 'gdpdef_bea';
model_info.instrument_field = opts.instrument_field;
model_info.instrument_label = opts.instrument_label;
model_info.lpcom_field = opts.lpcom_field;
model_info.lpcom_source = opts.lpcom_source;
model_info.sample_alignment_method = meta_fields.sample_alignment_method;
model_info.missing_value_treatment = meta_fields.missing_value_treatment;
model_info.shock_1_field = opts.shock_1_field;
model_info.shock_2_field = opts.shock_2_field;
model_info.shock_1_label = opts.shock_1_label;
model_info.shock_2_label = opts.shock_2_label;
model_info.figure_title = opts.figure_title;
model_info.row_order = opts.row_order;
model_info.zero_filled_shock_1_obs = meta_fields.zero_filled_shock_1_obs;
model_info.zero_filled_shock_2_obs = meta_fields.zero_filled_shock_2_obs;
model_info.lpcom_bridge_intercept = bridge_intercept;
model_info.lpcom_bridge_slope = bridge_slope;
model_info.lpcom_bridge_corr = bridge_corr;
if strcmp(opts.shock_1_field, 'mp1_tc') && strcmp(opts.shock_2_field, 'rr_3')
    model_info.zero_filled_gk_obs = meta_fields.zero_filled_shock_1_obs;
    model_info.zero_filled_rr_obs = meta_fields.zero_filled_shock_2_obs;
end

end

function opts = fill_default_opts(cfg, opts)

% Centralize every configurable MP-VAR choice here so wrapper scripts only
% override the pieces that differ from the baseline.
opts.datafile = get_opt(opts, 'datafile', cfg.datafile);
opts.sample_start = get_opt(opts, 'sample_start', cfg.sample_start);
opts.sample_end = get_opt(opts, 'sample_end', cfg.sample_end);
opts.n_lags = get_opt(opts, 'n_lags', 4);
opts.constant = get_opt(opts, 'constant', 2);
opts.IRF_hor = get_opt(opts, 'IRF_hor', 100);
opts.n_draws = get_opt(opts, 'n_draws', 10000);
opts.shock_1_field = get_opt(opts, 'shock_1_field', 'mp1_tc');
opts.shock_2_field = get_opt(opts, 'shock_2_field', 'rr_3');
opts.shock_1_label = get_opt(opts, 'shock_1_label', 'Gertler--Karadi Shock');
opts.shock_2_label = get_opt(opts, 'shock_2_label', 'Romer--Romer Shock');
opts.instrument_field = get_opt(opts, 'instrument_field', 'ffr');
opts.instrument_label = get_opt(opts, 'instrument_label', 'Interest Rate');
opts.lpcom_field = get_opt(opts, 'lpcom_field', 'lpcom');
opts.lpcom_source = get_opt(opts, 'lpcom_source', 'legacy_lpcom');
opts.figure_title = get_opt(opts, 'figure_title', 'Baseline Monetary-Policy Shock IRFs');
opts.model_label = get_opt(opts, 'model_label', 'Baseline MP VAR');
opts.row_order = get_opt(opts, 'row_order', [2 1]);

end

function value = get_opt(opts, field_name, default_value)

% Reuse the provided option when present; otherwise fall back to the fixed
% thesis default.
if isfield(opts, field_name) && numel(opts.(field_name)) ~= 0
    value = opts.(field_name);
else
    value = default_value;
end

end

function series = read_required_series(data_table, field_name)

% Make missing shock columns fail loudly when appendix robustness is added.

if ~ismember(field_name, data_table.Properties.VariableNames)
    error('Required policy-shock series "%s" is missing from the frozen thesis dataset.', field_name);
end

series = data_table.(field_name);

end

function [intercept, slope, corr_value] = infer_lpcom_bridge(data_table)

% Recover the bridge metadata when the post-ZLB file carries both the
% legacy and replacement commodity-price series.

intercept = NaN;
slope = NaN;
corr_value = NaN;

required_fields = {'lpcom_legacy', 'lpcom_wpsid62_log'};
% The bridge metadata only exists in the post-ZLB file, so return NaN when
% the baseline file does not carry both overlap series.
if ~all(ismember(required_fields, data_table.Properties.VariableNames))
    return
end

legacy = data_table.lpcom_legacy;
replacement = data_table.lpcom_wpsid62_log;
valid_idx = isfinite(legacy) & isfinite(replacement);
% Estimate the simple linear overlap bridge used when the continuation
% series has to be put onto the legacy scale.
if ~any(valid_idx)
    return
end

X = [ones(sum(valid_idx), 1), replacement(valid_idx)];
beta = X \ legacy(valid_idx);
intercept = beta(1);
slope = beta(2);
corr_value = corr(legacy(valid_idx), replacement(valid_idx));

end

function sample_info = fixed_sample_info(date, requested_start, requested_end, model_label)

% Use one fixed common sample and no delayed-start logic.

start_idx = find(date == requested_start, 1);
end_idx = find(date == requested_end, 1);
% The thesis baseline and the extension both use one fixed sample window.
if numel(start_idx) == 0 || numel(end_idx) == 0
    error('%s sample endpoints %.2f to %.2f are not present in the dataset.', ...
        model_label, requested_start, requested_end);
end

if end_idx < start_idx
    error('%s sample end precedes sample start.', model_label);
end

sample_info = struct();
sample_info.requested_start = requested_start;
sample_info.requested_end = requested_end;
sample_info.start_idx = start_idx;
sample_info.end_idx = end_idx;
sample_info.sample_idx = (start_idx:end_idx)';
sample_info.effective_start = date(start_idx);
sample_info.effective_end = date(end_idx);
sample_info.allow_delayed_start = false;

end
