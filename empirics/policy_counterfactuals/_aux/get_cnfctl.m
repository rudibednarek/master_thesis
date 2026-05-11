function results = get_cnfctl(rule, IS_oil_var, varargin)

% Adapted from the McKay-Wolf policy-counterfactual replication workflow.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: combine the baseline oil-shock path with posterior MP
% transmission draws to construct one feasible counterfactual.
% Inputs: rule object, baseline oil VAR object, and one or more
% monetary-policy shock objects.
% Outputs: posterior counterfactual paths, implementation error, and
% metadata needed by the manuscript and supplementary checks.
% McKay-Wolf implementation link: thesis counterpart to the get_cnfctl helper.
% Economic interpretation: the oil-news shock path is the historical
% non-policy disturbance being re-evaluated. The counterfactual varies only
% the policy response that can be spanned by the estimated MP shock IRFs.

[policy_shocks, opts] = parse_inputs(varargin{:});

% Use the shortest horizon available across the oil VAR and every policy
% shock object so all matrices conform.
max_horizon = size(IS_oil_var.IRF_OLS, 1);
for i_shock = 1:numel(policy_shocks)
    max_horizon = min(max_horizon, size(policy_shocks{i_shock}.IRF, 1));
end

if isfield(opts, 'horizon') && ~isempty(opts.horizon)
    T = min(opts.horizon, max_horizon);
else
    T = max_horizon;
end

y_z  = IS_oil_var.IRF_OLS(1:T, 1);
pi_z = IS_oil_var.IRF_OLS(1:T, 2);
ib_z = IS_oil_var.IRF_OLS(1:T, 3);

% The thesis release keeps the baseline non-policy path fixed at the OLS
% estimate and propagates uncertainty only through the policy-shock draws.
% This matches the thesis object: a feasible rule counterfactual conditional
% on the retained oil-shock path, not a joint resampling of all shocks.
n_draws = inf;
for i_shock = 1:numel(policy_shocks)
    n_draws = min(n_draws, size(policy_shocks{i_shock}.IRF, 3));
end
n_policy_shocks = numel(policy_shocks);

y_cnfctl_draws   = NaN(T, n_draws);
pi_cnfctl_draws  = NaN(T, n_draws);
ib_cnfctl_draws  = NaN(T, n_draws);
rule_error_draws = NaN(T, n_draws);
nu_cnfctl_draws  = NaN(n_policy_shocks, n_draws);

% Solve the feasible counterfactual once for each joint posterior draw of
% the policy shocks.
for i_draw = 1:n_draws
    Theta_y = NaN(T, n_policy_shocks);
    Theta_pi = NaN(T, n_policy_shocks);
    Theta_ib = NaN(T, n_policy_shocks);
    for i_shock = 1:n_policy_shocks
        % Each Theta matrix stacks one variable's response to every policy
        % shock at this posterior draw.
        Theta_y(:, i_shock) = policy_shocks{i_shock}.IRF(1:T, 1, i_draw);
        Theta_pi(:, i_shock) = policy_shocks{i_shock}.IRF(1:T, 2, i_draw);
        Theta_ib(:, i_shock) = policy_shocks{i_shock}.IRF(1:T, 3, i_draw);
    end

    [y_z_var, pi_z_var, ib_z_var, nu_z_var, rule_error_var] = cnfctl_fn( ...
        rule.A_y, rule.A_pi, rule.A_ib, Theta_pi, Theta_y, Theta_ib, pi_z, y_z, ib_z);

    % Store the feasible paths, the rule residual, and the implied policy-
    % shock weights for this draw.
    y_cnfctl_draws(:,i_draw)   = y_z_var;
    pi_cnfctl_draws(:,i_draw)  = pi_z_var;
    ib_cnfctl_draws(:,i_draw)  = ib_z_var;
    rule_error_draws(:,i_draw) = rule_error_var;
    nu_cnfctl_draws(:,i_draw)  = nu_z_var;
end

y_stats = summarize_draws(y_cnfctl_draws);
pi_stats = summarize_draws(pi_cnfctl_draws);
ib_stats = summarize_draws(ib_cnfctl_draws);
rule_error_stats = summarize_draws(rule_error_draws);

% Collect both the fixed baseline paths and the posterior summaries of the
% feasible counterfactual.
results = struct();
results.rule_name = rule.rule_name;
results.rule_label = rule.rule_label;
results.target_label = rule.target_label;
results.rule_object_label = rule.rule_object_label;
results.rule = rule;
results.T = T;
results.n_draws = n_draws;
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
results.rule_error_draws = rule_error_draws;
results.rule_error_med = rule_error_stats.med;
results.rule_error_lb = rule_error_stats.lb;
results.rule_error_ub = rule_error_stats.ub;
results.nu_cnfctl_draws = nu_cnfctl_draws;
results.n_policy_shocks = n_policy_shocks;
results.oil_var_sample_start_effective = IS_oil_var.sample_start_effective;
results.oil_var_sample_end_effective = IS_oil_var.sample_end_effective;
results.mp_sample_start_effective = policy_shocks{1}.sample_start_effective;
results.mp_sample_end_effective = policy_shocks{1}.sample_end_effective;

if rule.plot_target
    % For plotting only, recover the rule-implied inflation target line
    % conditional on the feasible growth and interest-rate paths.
    target_draws = NaN(T, n_draws);
    % Recover the rule-implied inflation target consistent with the
    % feasible growth and instrument paths, for plotting only.
    for i_draw = 1:n_draws
        target_draws(:,i_draw) = -(rule.A_pi \ ...
            (rule.A_y * y_cnfctl_draws(:,i_draw) + rule.A_ib * ib_cnfctl_draws(:,i_draw)));
    end
    target_stats = summarize_draws(target_draws);
    results.pi_cnfctl_target_med = target_stats.med;
    results.pi_cnfctl_target_lb = target_stats.lb;
    results.pi_cnfctl_target_ub = target_stats.ub;
end

end

function [policy_shocks, opts] = parse_inputs(varargin)

% Accept either individual MP shock structs or a cell array of them.

policy_shocks = {};
opts = struct();

% Allow callers to pass the policy shocks either one by one or as a cell
% array, plus an optional trailing options struct.
for i_arg = 1:numel(varargin)
    arg = varargin{i_arg};
    if iscell(arg)
        policy_shocks = [policy_shocks, arg]; %#ok<AGROW>
    elseif isstruct(arg) && isfield(arg, 'IRF') && isfield(arg, 'IRF_OLS')
        policy_shocks{end + 1} = arg; %#ok<AGROW>
    elseif isstruct(arg)
        opts = arg;
    else
        error('Unsupported input passed to get_cnfctl.');
    end
end

if isempty(policy_shocks)
    error('get_cnfctl requires at least one monetary-policy shock object.');
end

end

function label = pick_instrument_label(IS_oil_var, IS_mp)

% Prefer the oil VAR label because it is the object that defines the
% baseline path plotted in the counterfactual figure.
label = 'Interest Rate';
if isfield(IS_oil_var, 'instrument_label') && ~isempty(IS_oil_var.instrument_label)
    label = IS_oil_var.instrument_label;
elseif isfield(IS_mp, 'instrument_label') && ~isempty(IS_mp.instrument_label)
    label = IS_mp.instrument_label;
end

end

function field_name = pick_instrument_field(IS_oil_var, IS_mp)

% Mirror the label logic for the underlying series name.
field_name = 'ffr';
if isfield(IS_oil_var, 'instrument_field') && ~isempty(IS_oil_var.instrument_field)
    field_name = IS_oil_var.instrument_field;
elseif isfield(IS_mp, 'instrument_field') && ~isempty(IS_mp.instrument_field)
    field_name = IS_mp.instrument_field;
end

end
