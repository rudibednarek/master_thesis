function [IS_oil_var, model_info] = estimate_oil_var(cfg, opts)

% Adapted from the McKay-Wolf non-policy VAR replication workflow.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: estimate the baseline oil-news VAR that supplies the historical
% non-policy shock path.
% Inputs: thesis config and optional validation overrides.
% Outputs: oil-shock IRF object plus model diagnostics.
% McKay-Wolf implementation link: thesis counterpart to the non-policy VAR stage.

if nargin < 1 || numel(fieldnames(cfg)) == 0
    cfg = startup_thesis();
end
if nargin < 2 || numel(fieldnames(opts)) == 0
    opts = struct();
end

% Merge optional overrides with the fixed thesis oil-VAR defaults.
opts = fill_default_opts(cfg, opts);

% Read the frozen runtime CSV once through the shared validator so the oil
% VAR and the MP VAR use identical parsing and BEA transformations.
required_columns = {'date', 'rgdp_bea', 'gdpdef_bea', ...
    opts.nonpolicy_shock_name, opts.instrument_field};
data = load_thesis_data(opts.datafile, struct( ...
    'required_columns', {required_columns}, ...
    'sample_start', opts.sample_start, ...
    'sample_end', opts.sample_end, ...
    'contract_name', 'Oil VAR dataset'));
data_table = data.table;
date = data.date;
activity = data.rgdp_growth;
infl = data.infl_gdpdef;

% Select the oil-news shock and the policy instrument used in this sample.
shock_series = data_table.(opts.nonpolicy_shock_name);
instrument = read_required_series(data_table, opts.instrument_field);

% Recursive ordering: oil shock first, then growth, inflation, and the
% policy instrument last.
vardata_full = [shock_series activity infl instrument];
% The oil VAR keeps the fixed 1975Q1-2007Q4 window with no zero-fill or
% delayed-start approximation.
sample_info = select_estimation_sample(date, opts.sample_start, opts.sample_end, vardata_full, false, 'Oil VAR');
vardata = vardata_full(sample_info.sample_idx, :);

series_names = {'Shock', 'Real GDP Growth', 'Inflation', opts.instrument_label};
% Identify the oil shock as the first recursive shock and keep the full
% recursive IRFs before trimming the unused shock dimension.
[IS_full, model_info] = estimate_cholesky_var(vardata, opts.n_lags, opts.constant, opts.IRF_hor, opts.n_draws, 1);

IS_oil_var = IS_full;
IS_oil_var.IRF = IS_oil_var.IRF(:, 2:4, :);
IS_oil_var.IRF_med = IS_oil_var.IRF_med(:, 2:4, :);
IS_oil_var.IRF_lb = IS_oil_var.IRF_lb(:, 2:4, :);
IS_oil_var.IRF_ub = IS_oil_var.IRF_ub(:, 2:4, :);
IS_oil_var.IRF_OLS = IS_oil_var.IRF_OLS(:, 2:4, :);
IS_oil_var.activity_var_spec = 'rgdp_bea_growth';
IS_oil_var.inflation_source = 'gdpdef_bea';
IS_oil_var.sample_start_requested = sample_info.requested_start;
IS_oil_var.sample_end_requested = sample_info.requested_end;
IS_oil_var.sample_start_effective = sample_info.effective_start;
IS_oil_var.sample_end_effective = sample_info.effective_end;
IS_oil_var.sample_alignment_method = 'fixed_window_no_imputation';
IS_oil_var.missing_value_treatment = 'none';
IS_oil_var.fixed_sample_matches_first_shock_obs = sample_info.effective_start == first_observed_shock_date(shock_series, date);
IS_oil_var.nonpolicy_shock_name = opts.nonpolicy_shock_name;
IS_oil_var.instrument_field = opts.instrument_field;
IS_oil_var.instrument_label = opts.instrument_label;
IS_oil_var.n_lags = opts.n_lags;
IS_oil_var.IRF_hor = opts.IRF_hor;
IS_oil_var.n_draws = opts.n_draws;
IS_oil_var.constant = opts.constant;
IS_oil_var.series_names = series_names;

% Store the underlying transformed data and sample metadata for later
% diagnostics and manuscript checks.
model_info.series_names = series_names;
model_info.sample_info = sample_info;
model_info.activity = activity(sample_info.sample_idx);
model_info.infl = infl(sample_info.sample_idx);
model_info.instrument = instrument(sample_info.sample_idx);
model_info.shock_series = shock_series(sample_info.sample_idx);
model_info.date = date(sample_info.sample_idx);
model_info.activity_label = 'Real GDP Growth';
model_info.inflation_source = 'gdpdef_bea';
model_info.nonpolicy_shock_name = opts.nonpolicy_shock_name;
model_info.instrument_field = opts.instrument_field;
model_info.instrument_label = opts.instrument_label;
model_info.sample_alignment_method = IS_oil_var.sample_alignment_method;
model_info.missing_value_treatment = IS_oil_var.missing_value_treatment;
model_info.fixed_sample_matches_first_shock_obs = IS_oil_var.fixed_sample_matches_first_shock_obs;

end

function opts = fill_default_opts(cfg, opts)

% These are the fixed thesis defaults for the oil-news VAR.
opts.datafile = get_opt(opts, 'datafile', cfg.datafile);
opts.sample_start = get_opt(opts, 'sample_start', cfg.sample_start);
opts.sample_end = get_opt(opts, 'sample_end', cfg.sample_end);
opts.n_lags = get_opt(opts, 'n_lags', 3);
opts.constant = get_opt(opts, 'constant', 2);
opts.IRF_hor = get_opt(opts, 'IRF_hor', 100);
opts.n_draws = get_opt(opts, 'n_draws', 10000);
opts.nonpolicy_shock_name = get_opt(opts, 'nonpolicy_shock_name', cfg.nonpolicy_shock_name);
opts.instrument_field = get_opt(opts, 'instrument_field', 'ffr');
opts.instrument_label = get_opt(opts, 'instrument_label', 'Interest Rate');

end

function value = get_opt(opts, field_name, default_value)

% Small helper so overrides can remain sparse and readable.
if isfield(opts, field_name) && numel(opts.(field_name)) ~= 0
    value = opts.(field_name);
else
    value = default_value;
end

end

function series = read_required_series(data_table, field_name)

% Make instrument changes fail loudly when the requested series is absent.
if ~ismember(field_name, data_table.Properties.VariableNames)
    error('Required series "%s" is missing from the selected dataset.', field_name);
end

series = data_table.(field_name);

end

function first_date = first_observed_shock_date(shock_series, date)

% Record whether the requested fixed sample starts exactly where the oil
% shock first enters the processed dataset.

idx = find(isfinite(shock_series), 1, 'first');
% This records when the shock first becomes available in the processed
% dataset so the sample discussion can state whether the fixed window begins
% exactly at first observation.
if numel(idx) == 0
    error('Oil shock series has no observed entries.');
end

first_date = date(idx);

end
