function results = get_optpol(IS_oil_var, varargin)

% Adapted from the McKay-Wolf policy-counterfactual replication workflow.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: construct the finite-span optimal-policy counterfactual.
% Inputs: baseline oil VAR object plus one or more monetary-policy shock
% objects. Optional trailing struct can override the horizon or loss
% preferences.
% Outputs: posterior paths, policy-shock weights, and metadata aligned with
% the rule-counterfactual result struct.
% McKay-Wolf implementation link: thesis counterpart to the optimal-policy
% helper, specialized to the thesis loss function and oil-shock object.

[policy_shocks, opts] = parse_inputs(varargin{:});

max_horizon = size(IS_oil_var.IRF_OLS, 1);
for i_shock = 1:numel(policy_shocks)
    max_horizon = min(max_horizon, size(policy_shocks{i_shock}.IRF, 1));
end

if isfield(opts, 'horizon') && ~isempty(opts.horizon)
    T = min(opts.horizon, max_horizon);
else
    T = max_horizon;
end

prefs = set_polpref(T, get_pref_overrides(opts));

y_z = IS_oil_var.IRF_OLS(1:T, 1);
pi_z = IS_oil_var.IRF_OLS(1:T, 2);
ib_z = IS_oil_var.IRF_OLS(1:T, 3);

n_draws = inf;
for i_shock = 1:numel(policy_shocks)
    n_draws = min(n_draws, size(policy_shocks{i_shock}.IRF, 3));
end
n_policy_shocks = numel(policy_shocks);

y_cnfctl_draws = NaN(T, n_draws);
pi_cnfctl_draws = NaN(T, n_draws);
ib_cnfctl_draws = NaN(T, n_draws);
nu_cnfctl_draws = NaN(n_policy_shocks, n_draws);

for i_draw = 1:n_draws
    Theta_y = NaN(T, n_policy_shocks);
    Theta_pi = NaN(T, n_policy_shocks);
    Theta_ib = NaN(T, n_policy_shocks);
    for i_shock = 1:n_policy_shocks
        Theta_y(:, i_shock) = policy_shocks{i_shock}.IRF(1:T, 1, i_draw);
        Theta_pi(:, i_shock) = policy_shocks{i_shock}.IRF(1:T, 2, i_draw);
        Theta_ib(:, i_shock) = policy_shocks{i_shock}.IRF(1:T, 3, i_draw);
    end

    [y_var, pi_var, ib_var, nu_var] = optpol_fn( ...
        prefs.W_pi, prefs.W_y, Theta_pi, Theta_y, Theta_ib, pi_z, y_z, ib_z);

    y_cnfctl_draws(:, i_draw) = y_var;
    pi_cnfctl_draws(:, i_draw) = pi_var;
    ib_cnfctl_draws(:, i_draw) = ib_var;
    nu_cnfctl_draws(:, i_draw) = nu_var;
end

y_stats = summarize_draws(y_cnfctl_draws);
pi_stats = summarize_draws(pi_cnfctl_draws);
ib_stats = summarize_draws(ib_cnfctl_draws);

results = struct();
results.rule_name = 'finite_span_optimal_policy';
results.rule_label = 'Optimal Policy';
results.rule_object_label = 'loss-minimizing path';
results.T = T;
results.n_draws = n_draws;
results.n_policy_shocks = n_policy_shocks;
results.activity_label = 'Real GDP Growth';
results.inflation_source = IS_oil_var.inflation_source;
results.instrument_label = pick_instrument_label(IS_oil_var, policy_shocks{1});
results.instrument_field = pick_instrument_field(IS_oil_var, policy_shocks{1});
results.y_z = y_z;
results.pi_z = pi_z;
results.ib_z = ib_z;
results.y_cnfctl_draws = y_cnfctl_draws;
results.pi_cnfctl_draws = pi_cnfctl_draws;
results.ib_cnfctl_draws = ib_cnfctl_draws;
results.y_cnfctl_med = y_stats.med;
results.y_cnfctl_lb = y_stats.lb;
results.y_cnfctl_ub = y_stats.ub;
results.pi_cnfctl_med = pi_stats.med;
results.pi_cnfctl_lb = pi_stats.lb;
results.pi_cnfctl_ub = pi_stats.ub;
results.ib_cnfctl_med = ib_stats.med;
results.ib_cnfctl_lb = ib_stats.lb;
results.ib_cnfctl_ub = ib_stats.ub;
results.nu_cnfctl_draws = nu_cnfctl_draws;
results.oil_var_sample_start_effective = IS_oil_var.sample_start_effective;
results.oil_var_sample_end_effective = IS_oil_var.sample_end_effective;
results.mp_sample_start_effective = policy_shocks{1}.sample_start_effective;
results.mp_sample_end_effective = policy_shocks{1}.sample_end_effective;
results.loss = compute_quadratic_loss(results, get_pref_overrides(opts));

end

function [policy_shocks, opts] = parse_inputs(varargin)

policy_shocks = {};
opts = struct();

for i_arg = 1:numel(varargin)
    arg = varargin{i_arg};
    if iscell(arg)
        policy_shocks = [policy_shocks, arg]; %#ok<AGROW>
    elseif isstruct(arg) && isfield(arg, 'IRF') && isfield(arg, 'IRF_OLS')
        policy_shocks{end + 1} = arg; %#ok<AGROW>
    elseif isstruct(arg)
        opts = arg;
    else
        error('Unsupported input passed to get_optpol.');
    end
end

if isempty(policy_shocks)
    error('get_optpol requires at least one monetary-policy shock object.');
end

end

function overrides = get_pref_overrides(opts)

overrides = struct();
if isfield(opts, 'pref_overrides') && isstruct(opts.pref_overrides)
    overrides = opts.pref_overrides;
end

end

function label = pick_instrument_label(IS_oil_var, IS_mp)

label = 'Interest Rate';
if isfield(IS_oil_var, 'instrument_label') && ~isempty(IS_oil_var.instrument_label)
    label = IS_oil_var.instrument_label;
elseif isfield(IS_mp, 'instrument_label') && ~isempty(IS_mp.instrument_label)
    label = IS_mp.instrument_label;
end

end

function field_name = pick_instrument_field(IS_oil_var, IS_mp)

field_name = 'ib';
if isfield(IS_oil_var, 'instrument_field') && ~isempty(IS_oil_var.instrument_field)
    field_name = IS_oil_var.instrument_field;
elseif isfield(IS_mp, 'instrument_field') && ~isempty(IS_mp.instrument_field)
    field_name = IS_mp.instrument_field;
end

end
