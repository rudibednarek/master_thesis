function [IS_1, IS_2, model_info] = estimate_mp_var_swanson_2019(cfg, opts)

% Estimate the retained Swanson forward-guidance/target-rate monetary-policy
% VAR for the 2019Q2 shadow-rate extension.

if nargin < 1 || isempty(cfg)
    cfg = startup_thesis_2019();
end
if nargin < 2 || isempty(opts)
    opts = struct();
end
opts = fill_default_opts(cfg, opts);

required_columns = unique([{'date', 'rgdp_bea', 'gdpdef_bea'}, opts.shock_fields, ...
    {opts.lpcom_field, opts.instrument_field}], 'stable');
data = load_thesis_data(opts.datafile, struct( ...
    'required_columns', {required_columns}, ...
    'sample_start', opts.sample_start, ...
    'sample_end', opts.sample_end, ...
    'contract_name', opts.model_label));
data_table = data.table;
date = data.date;
activity = data.rgdp_growth;
infl = data.infl_gdpdef;
lpcom = read_required_series(data_table, opts.lpcom_field);
instrument = read_required_series(data_table, opts.instrument_field);

fg_shock = read_required_series(data_table, opts.shock_fields{1});
target_shock = read_required_series(data_table, opts.shock_fields{2});
vardata_full = [fg_shock, activity, infl, lpcom, target_shock, instrument];
series_names = {opts.shock_labels{1}, 'Real GDP Growth', 'Inflation', ...
    'Commodity Prices', opts.shock_labels{2}, opts.instrument_label};

sample_info = fixed_sample_info(date, opts.sample_start, opts.sample_end, opts.model_label);
vardata = vardata_full(sample_info.sample_idx, :);
if any(isnan(vardata), 'all')
    missing_counts = sum(isnan(vardata), 1);
    error('%s contains missing observations inside the fixed Swanson sample: %s', ...
        opts.model_label, mat2str(missing_counts));
end

[IS_full, model_info] = estimate_cholesky_var(vardata, opts.n_lags, opts.constant, ...
    opts.IRF_hor, opts.n_draws, opts.shock_positions);

IS_1 = attach_metadata(extract_policy_shock(IS_full, 1, opts.outcome_positions), ...
    cfg, opts, sample_info, series_names, 1);
IS_2 = attach_metadata(extract_policy_shock(IS_full, 2, opts.outcome_positions), ...
    cfg, opts, sample_info, series_names, 2);

model_info.series_names = series_names;
model_info.sample_info = sample_info;
model_info.activity = activity(sample_info.sample_idx);
model_info.infl = infl(sample_info.sample_idx);
model_info.instrument = instrument(sample_info.sample_idx);
model_info.lpcom = lpcom(sample_info.sample_idx);
model_info.date = date(sample_info.sample_idx);
model_info.(opts.shock_fields{1}) = fg_shock(sample_info.sample_idx);
model_info.(opts.shock_fields{2}) = target_shock(sample_info.sample_idx);
model_info.activity_label = 'Real GDP Growth';
model_info.inflation_source = 'gdpdef_bea';
model_info.instrument_field = opts.instrument_field;
model_info.instrument_label = opts.instrument_label;
model_info.lpcom_field = opts.lpcom_field;
model_info.lpcom_source = opts.lpcom_source;
model_info.shock_fields = opts.shock_fields;
model_info.shock_labels = opts.shock_labels;
model_info.shock_positions = opts.shock_positions;
model_info.outcome_positions = opts.outcome_positions;
model_info.ordering_label = opts.ordering_label;
model_info.ordering_type = 'fg_target';
model_info.sample_alignment_method = 'fixed_window_no_zero_fill';
model_info.missing_value_treatment = 'none_required_within_fixed_window';

end

function opts = fill_default_opts(cfg, opts)

opts.datafile = get_opt(opts, 'datafile', cfg.datafile);
opts.sample_start = get_opt(opts, 'sample_start', cfg.sample_start);
opts.sample_end = get_opt(opts, 'sample_end', cfg.sample_end);
opts.n_lags = get_opt(opts, 'n_lags', cfg.n_lags);
opts.constant = get_opt(opts, 'constant', cfg.constant);
opts.IRF_hor = get_opt(opts, 'IRF_hor', cfg.IRF_hor);
opts.n_draws = get_opt(opts, 'n_draws', cfg.n_draws);
opts.shock_fields = get_opt(opts, 'shock_fields', cfg.mp_shock_fields);
opts.shock_labels = get_opt(opts, 'shock_labels', cfg.mp_shock_labels);
opts.shock_positions = get_opt(opts, 'shock_positions', cfg.mp_shock_positions);
opts.outcome_positions = get_opt(opts, 'outcome_positions', cfg.mp_outcome_positions);
opts.instrument_field = get_opt(opts, 'instrument_field', cfg.instrument_field);
opts.instrument_label = get_opt(opts, 'instrument_label', cfg.instrument_label);
opts.lpcom_field = get_opt(opts, 'lpcom_field', cfg.lpcom_field);
opts.lpcom_source = get_opt(opts, 'lpcom_source', cfg.lpcom_source);
opts.ordering_label = get_opt(opts, 'ordering_label', cfg.mp_ordering_label);
opts.model_label = get_opt(opts, 'model_label', 'Post-ZLB 2019Q2 Swanson FG-Target MP VAR');

end

function value = get_opt(opts, field_name, default_value)

if isfield(opts, field_name) && ~isempty(opts.(field_name))
    value = opts.(field_name);
else
    value = default_value;
end

end

function series = read_required_series(data_table, field_name)

if ~ismember(field_name, data_table.Properties.VariableNames)
    error('Required Swanson extension series "%s" is missing.', field_name);
end
series = data_table.(field_name);

end

function IS_obj = extract_policy_shock(IS_full, shock_index, outcome_positions)

IS_obj = struct();
IS_obj.IRF = squeeze(IS_full.IRF(:, outcome_positions, shock_index, :));
IS_obj.IRF_lb = squeeze(IS_full.IRF_lb(:, outcome_positions, shock_index));
IS_obj.IRF_ub = squeeze(IS_full.IRF_ub(:, outcome_positions, shock_index));
IS_obj.IRF_med = squeeze(IS_full.IRF_med(:, outcome_positions, shock_index));
IS_obj.IRF_OLS = squeeze(IS_full.IRF_OLS(:, outcome_positions, shock_index));

end

function IS_obj = attach_metadata(IS_obj, cfg, opts, sample_info, series_names, shock_index)

IS_obj.shock_field = opts.shock_fields{shock_index};
IS_obj.shock_label = opts.shock_labels{shock_index};
IS_obj.shock_index = shock_index;
IS_obj.shock_position = opts.shock_positions(shock_index);
IS_obj.figure_title = 'Post-ZLB 2019Q2 Swanson FG-Target Monetary-Policy Shock IRFs';
IS_obj.activity_var_spec = 'rgdp_bea_growth';
IS_obj.inflation_source = 'gdpdef_bea';
IS_obj.instrument_field = opts.instrument_field;
IS_obj.instrument_label = opts.instrument_label;
IS_obj.lpcom_field = opts.lpcom_field;
IS_obj.lpcom_source = opts.lpcom_source;
IS_obj.sample_start_requested = sample_info.requested_start;
IS_obj.sample_end_requested = sample_info.requested_end;
IS_obj.sample_start_effective = sample_info.effective_start;
IS_obj.sample_end_effective = sample_info.effective_end;
IS_obj.sample_alignment_method = 'fixed_window_no_zero_fill';
IS_obj.missing_value_treatment = 'none_required_within_fixed_window';
IS_obj.series_names = series_names;
IS_obj.ordering_label = opts.ordering_label;
IS_obj.ordering_type = 'fg_target';
IS_obj.n_lags = opts.n_lags;
IS_obj.IRF_hor = opts.IRF_hor;
IS_obj.n_draws = opts.n_draws;
IS_obj.constant = opts.constant;
IS_obj.variant_tag = cfg.variant_tag;
IS_obj.variant_label = cfg.variant_label;

end

function sample_info = fixed_sample_info(date, requested_start, requested_end, model_label)

start_idx = find(date == requested_start, 1);
end_idx = find(date == requested_end, 1);
if isempty(start_idx) || isempty(end_idx)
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
