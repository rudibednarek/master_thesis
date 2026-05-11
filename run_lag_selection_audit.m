function results = run_lag_selection_audit(max_lag)

% Purpose: evaluate standard VAR lag-length criteria on the exact retained
% thesis sample and preprocessing choices.
% Inputs: optional maximum lag order to consider; defaults to 8.
% Outputs: printed lag-selection tables plus the appendix LaTeX summary
% imported by the thesis.
% Pipeline role: diagnostic check on whether AIC/BIC/HQ support the
% retained main-specification lag orders used in the thesis.

if nargin < 1 || isempty(max_lag)
    max_lag = 8;
end

cfg = startup_thesis();
data = load_thesis_data(cfg.datafile, struct( ...
    'sample_start', cfg.sample_start, ...
    'sample_end', cfg.sample_end, ...
    'contract_name', 'Lag selection audit'));

oil_vardata = build_oil_vardata(cfg, data);
mp_vardata = build_mp_vardata(cfg, data);

results = struct();
results.max_lag = max_lag;
results.oil = evaluate_lag_grid(oil_vardata, 2, max_lag, 'Oil VAR');
results.mp = evaluate_lag_grid(mp_vardata, 2, max_lag, 'Monetary-Policy VAR');
results.summary_table = table( ...
    ["Oil VAR"; "Monetary-Policy VAR"], ...
    [3; 4], ...
    [results.oil.aic_choice; results.mp.aic_choice], ...
    [results.oil.bic_choice; results.mp.bic_choice], ...
    [results.oil.hq_choice; results.mp.hq_choice], ...
    [results.oil.T_common; results.mp.T_common], ...
    'VariableNames', {'var_block','retained_lag','aic_choice','bic_choice','hq_choice','common_sample_obs'});

fprintf('\nLag selection audit on the retained thesis sample %s--%s\n', ...
    data.sample_start_label, data.sample_end_label);
fprintf('Deterministic terms: intercept plus linear trend in both VARs.\n');
fprintf('Criteria use a common effective sample for every lag up to p = %d.\n', max_lag);

print_result_block(results.oil);
print_result_block(results.mp);
write_results(cfg, results);

end

function vardata = build_oil_vardata(cfg, data)

data_table = data.table;
date = data.date;
activity = data.rgdp_growth;
infl = data.infl_gdpdef;
shock_series = data_table.(cfg.nonpolicy_shock_name);
instrument = data_table.ffr;

vardata_full = [shock_series activity infl instrument];
sample_info = select_estimation_sample(date, cfg.sample_start, cfg.sample_end, ...
    vardata_full, false, 'Oil VAR');
vardata = vardata_full(sample_info.sample_idx, :);

end

function vardata = build_mp_vardata(cfg, data)

data_table = data.table;
date = data.date;
activity = data.rgdp_growth;
infl = data.infl_gdpdef;

shock_1 = data_table.mp1_tc;
lpcom = data_table.lpcom;
shock_2 = data_table.rr_3;
instrument = data_table.ffr;

start_idx = find(date == cfg.sample_start, 1);
end_idx = find(date == cfg.sample_end, 1);
sample_idx = start_idx:end_idx;

vardata = [shock_1 activity infl lpcom shock_2 instrument];
vardata = vardata(sample_idx, :);

nonshock_cols = [2 3 4 6];
if any(isnan(vardata(:, nonshock_cols)), 'all')
    error(['Monetary-Policy VAR contains missing values in non-shock series ', ...
        'within the fixed sample.']);
end

vardata(:, [1 5]) = fillmissing(vardata(:, [1 5]), 'constant', 0);

end

function result = evaluate_lag_grid(vardata, constant, max_lag, model_label)

n_y = size(vardata, 2);
T_full = size(vardata, 1);
if max_lag >= T_full
    error('%s cannot evaluate lag orders up to %d with only %d observations.', ...
        model_label, max_lag, T_full);
end

common_rows = (max_lag + 1):T_full;
T_common = numel(common_rows);

lag = (1:max_lag)';
logdet_sigma = NaN(max_lag, 1);
aic = NaN(max_lag, 1);
bic = NaN(max_lag, 1);
hq = NaN(max_lag, 1);
n_params_eq = NaN(max_lag, 1);
n_params_system = NaN(max_lag, 1);

for p = 1:max_lag
    [X, Y] = build_common_var_system(vardata, p, constant, common_rows);
    B = X \ Y;
    U = Y - X * B;
    Sigma_u = (U' * U) / T_common;
    logdet_sigma(p) = stable_logdet(Sigma_u);
    n_params_eq(p) = size(X, 2);
    n_params_system(p) = n_y * n_params_eq(p);
    aic(p) = logdet_sigma(p) + 2 * n_params_system(p) / T_common;
    bic(p) = logdet_sigma(p) + log(T_common) * n_params_system(p) / T_common;
    hq(p) = logdet_sigma(p) + 2 * log(log(T_common)) * n_params_system(p) / T_common;
end

result = struct();
result.model_label = model_label;
result.max_lag = max_lag;
result.T_common = T_common;
result.n_y = n_y;
result.table = table(lag, n_params_eq, n_params_system, logdet_sigma, aic, bic, hq);
result.aic_choice = choose_min_lag(aic);
result.bic_choice = choose_min_lag(bic);
result.hq_choice = choose_min_lag(hq);

end

function [X, Y] = build_common_var_system(vardata, p, constant, common_rows)

n_y = size(vardata, 2);
T = numel(common_rows);
X = zeros(T, n_y * p + constant);
Y = vardata(common_rows, :);

for i_lag = 1:p
    source_rows = common_rows - i_lag;
    X(:, n_y * (i_lag - 1) + 1:n_y * i_lag) = vardata(source_rows, :);
end

if constant == 1
    X(:, n_y * p + 1) = ones(T, 1);
elseif constant == 2
    X(:, n_y * p + 1) = ones(T, 1);
    X(:, n_y * p + 2) = (1:T)';
elseif constant == 3
    X(:, n_y * p + 1) = ones(T, 1);
    X(:, n_y * p + 2) = (1:T)';
    X(:, n_y * p + 3) = ((1:T)'.^2);
else
    error('Unsupported deterministic specification code: %d', constant);
end

end

function value = stable_logdet(Sigma_u)

chol_factor = chol(Sigma_u, 'lower');
value = 2 * sum(log(diag(chol_factor)));

end

function lag_choice = choose_min_lag(values)

[~, lag_choice] = min(values);

end

function print_result_block(result)

fprintf('\n%s\n', result.model_label);
fprintf('Common effective sample after trimming to p <= %d: T = %d\n', ...
    result.max_lag, result.T_common);
disp(result.table)
fprintf('Selected lag by criterion: AIC = %d, BIC = %d, HQ = %d\n', ...
    result.aic_choice, result.bic_choice, result.hq_choice);

end

function write_results(cfg, results)

% Persist only the thesis-imported summary table.
write_summary_tex(results.summary_table, fullfile(cfg.var_results, 'table_appendix_lag_selection_summary.tex'));

end

function write_summary_tex(tbl, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Lag-Selection Audit on the Retained Thesis Sample}\n');
fprintf(fid, '\\label{tab:robustness_lag_selection}\n');
fprintf(fid, '\\begin{tabular}{lccccc}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'VAR block & Retained lag & AIC & BIC & HQ & Common $T$ \\\\\n');
fprintf(fid, '\\midrule\n');
for i_row = 1:height(tbl)
    fprintf(fid, '%s & %.0f & %.0f & %.0f & %.0f & %.0f \\\\\n', ...
        char(tbl.var_block(i_row)), tbl.retained_lag(i_row), tbl.aic_choice(i_row), ...
        tbl.bic_choice(i_row), tbl.hq_choice(i_row), tbl.common_sample_obs(i_row));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\end{table}\n');

end
