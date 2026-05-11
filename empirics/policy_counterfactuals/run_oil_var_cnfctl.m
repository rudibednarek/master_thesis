function results = run_oil_var_cnfctl(rule_name, figure_name, opts)

% Purpose: construct one thesis counterfactual for the oil-news shock using
% a selected monetary-policy shock span.
% Inputs: rule name, optionally the canonical output figure stem, and an
% optional struct selecting the saved MP VAR object and whether to write
% figures.
% Outputs: counterfactual paths, implementation error, loss summaries, and
% the thesis-visible figure files requested by the caller.
% McKay-Wolf implementation link: thesis counterpart to the run_inv_cnfctl stage.

if nargin < 1 || isempty(rule_name)
    rule_name = 'ngdp_growth';
end
if nargin < 3 || isempty(opts)
    opts = struct();
end

% Preserve the caller's working directory because this script changes into
% the counterfactual folder before loading saved VAR results.
orig_dir = pwd;
cleanup = onCleanup(@() cd(orig_dir)); %#ok<NASGU>

cfg = get_cfg(opts);
path = cfg.empirics_root;
task = [filesep 'policy_counterfactuals'];
opts = fill_default_opts(cfg, opts);

if nargin < 2 || isempty(figure_name)
    figure_name = default_figure_name(cfg, rule_name);
end

% Recreate the narrow path needed for the counterfactual layer and then
% load the saved oil VAR and MP VAR objects chosen by the caller.
addpath(fullfile(path, '_auxiliary_functions'))
addpath(fullfile(path, '_data'))
addpath(fullfile([path task], '_aux'))
addpath(fullfile(path, 'var_inputs', '_results'))

cd([path task]);

load(opts.oil_results_file, 'IS_oil_var');
mp_data = load(opts.mp_results_file);
policy_shocks = collect_policy_shocks(mp_data, opts.mp_results_file);

% Turn the rule name into the matrix object used by get_cnfctl.
rule = set_cnfctl_rule(rule_name, size(IS_oil_var.IRF_OLS, 1));

disp(['I am constructing the robust policy rule counterfactual: ' rule.rule_label '.'])
% Combine the fixed oil-shock baseline with the selected policy span and
% then evaluate the resulting paths under the retained loss function.
results = get_cnfctl(rule, IS_oil_var, policy_shocks);
results.loss = compute_quadratic_loss(results);
results.figure_name = figure_name;
results.policy_span_name = opts.policy_span_name;
results.mp_results_file = opts.mp_results_file;

if opts.write_figures
    % Export the three-panel counterfactual figure and, when imported by
    % the thesis, the separate rule-residual figure used to discuss
    % implementation error.
    write_counterfactual_figure(results, figure_name, opts);
    if opts.write_implementation_error
        write_implementation_error_figure(results, [figure_name '_implementation_error']);
    end
end

disp('Done!')

end

function policy_shocks = collect_policy_shocks(mp_data, mp_results_file)

% Accept the historical two-shock MAT files and the Swanson three-shock
% extension files without changing any baseline caller.
policy_shocks = {};
i_shock = 1;
while true
    field_name = sprintf('IS_%d', i_shock);
    if ~isfield(mp_data, field_name)
        break
    end
    policy_shocks{end + 1} = mp_data.(field_name); %#ok<AGROW>
    i_shock = i_shock + 1;
end

if isempty(policy_shocks)
    error('No monetary-policy shock objects IS_1, IS_2, ... found in %s.', mp_results_file);
end

end

function opts = fill_default_opts(cfg, opts)

% Default to the canonical baseline MAT files unless the appendix or the
% extension passes in alternative objects explicitly.
opts.mp_results_file = get_opt(opts, 'mp_results_file', fullfile(cfg.var_results, 'IS_mp_base.mat'));
opts.oil_results_file = get_opt(opts, 'oil_results_file', fullfile(cfg.var_results, 'IS_oil_var.mat'));
opts.policy_span_name = get_opt(opts, 'policy_span_name', 'GK_RR');
opts.write_figures = get_opt(opts, 'write_figures', true);
opts.write_implementation_error = get_opt(opts, 'write_implementation_error', true);
opts.comparison_result = get_opt(opts, 'comparison_result', []);
opts.comparison_label = get_opt(opts, 'comparison_label', 'Comparison median');

end

function write_counterfactual_figure(results, figure_name, opts)

IRF_hor_plot = min(30, results.T);
% Plot the counterfactual in the actual units returned by the estimator.
scale = 1;
bottom_margin = 0.23;
top_margin = 0.14;
plot_height = 1 - bottom_margin - top_margin;

colors.black = [0 0 0];
colors.dgrey = [130/255 130/255 130/255];
colors.blue = [22/255 90/255 138/255];
colors.lblue = 0.25 * colors.blue + 0.75 * [1 1 1];
colors.comparison = [64/255 136/255 104/255];

left_margin = 0.075;
right_margin = 0.035;
gapsize = 0.055;
plotwidth = (1 - left_margin - right_margin - 2 * gapsize) / 3;
left_pos = [left_margin, left_margin + gapsize + plotwidth, ...
    left_margin + 2 * gapsize + 2 * plotwidth];

fig = figure('Color', 'w');
set(fig, 'Position', [100 100 2200 950]);

subplot(1,3,1)
set(gca, 'FontSize', 16)
set(gca, 'TickLabelInterpreter', 'latex')
set(gca, 'Position', [left_pos(1) bottom_margin plotwidth plot_height])
% Panel 1: compare historical baseline growth with the feasible
% counterfactual growth path and its uncertainty band.
hold on
jbfill(1:IRF_hor_plot, (scale * results.y_cnfctl_lb(1:IRF_hor_plot))', ...
    (scale * results.y_cnfctl_ub(1:IRF_hor_plot))', colors.lblue, colors.lblue, 0, 1);
h_base = plot(1:IRF_hor_plot, scale * results.y_z(1:IRF_hor_plot), ':', ...
    'Color', colors.dgrey, 'LineWidth', 4);
h_cf = plot(1:IRF_hor_plot, scale * results.y_cnfctl_med(1:IRF_hor_plot), ...
    'Color', colors.blue, 'LineWidth', 4);
plot_comparison_line(opts, 'y_cnfctl_med', IRF_hor_plot, scale, colors);
if is_target_panel(results, 'y')
    yline(0, '--', 'Color', colors.black, 'LineWidth', 4)
else
    yline(0, '--', 'Color', colors.black, 'LineWidth', 1)
end
y_lim = compute_padded_ylim( ...
    scale * results.y_cnfctl_lb(1:IRF_hor_plot), ...
    scale * results.y_cnfctl_ub(1:IRF_hor_plot), ...
    scale * results.y_cnfctl_med(1:IRF_hor_plot), ...
    scale * results.y_z(1:IRF_hor_plot), ...
    comparison_series(opts, 'y_cnfctl_med', IRF_hor_plot, scale));
xlim([1 IRF_hor_plot])
ylim(y_lim)
title(results.activity_label, 'Interpreter', 'latex', 'FontSize', 22)
xlabel('Horizon', 'Interpreter', 'latex', 'FontSize', 18)
ylabel('\% Points', 'Interpreter', 'latex', 'FontSize', 18)
grid on
hold off

subplot(1,3,2)
set(gca, 'FontSize', 16)
set(gca, 'TickLabelInterpreter', 'latex')
set(gca, 'Position', [left_pos(2) bottom_margin plotwidth plot_height])
% Panel 2: compare inflation and, when relevant, overlay the rule-implied
% reference line implied by the chosen rule.
hold on
jbfill(1:IRF_hor_plot, (scale * results.pi_cnfctl_lb(1:IRF_hor_plot))', ...
    (scale * results.pi_cnfctl_ub(1:IRF_hor_plot))', colors.lblue, colors.lblue, 0, 1);
plot(1:IRF_hor_plot, scale * results.pi_z(1:IRF_hor_plot), ':', ...
    'Color', colors.dgrey, 'LineWidth', 4)
plot(1:IRF_hor_plot, scale * results.pi_cnfctl_med(1:IRF_hor_plot), ...
    'Color', colors.blue, 'LineWidth', 4)
plot_comparison_line(opts, 'pi_cnfctl_med', IRF_hor_plot, scale, colors);
if isfield(results, 'pi_cnfctl_target_med')
    h_target = plot(1:IRF_hor_plot, scale * results.pi_cnfctl_target_med(1:IRF_hor_plot), '--', ...
        'Color', colors.black, 'LineWidth', 4);
else
    h_target = [];
end
y_lim = compute_padded_ylim( ...
    scale * results.pi_cnfctl_lb(1:IRF_hor_plot), ...
    scale * results.pi_cnfctl_ub(1:IRF_hor_plot), ...
    scale * results.pi_cnfctl_med(1:IRF_hor_plot), ...
    scale * results.pi_z(1:IRF_hor_plot), ...
    conditional_target(results, IRF_hor_plot, scale), ...
    comparison_series(opts, 'pi_cnfctl_med', IRF_hor_plot, scale));
xlim([1 IRF_hor_plot])
ylim(y_lim)
title('Inflation', 'Interpreter', 'latex', 'FontSize', 22)
xlabel('Horizon', 'Interpreter', 'latex', 'FontSize', 18)
grid on
hold off

subplot(1,3,3)
set(gca, 'FontSize', 16)
set(gca, 'TickLabelInterpreter', 'latex')
set(gca, 'Position', [left_pos(3) bottom_margin plotwidth plot_height])
% Panel 3: show the implied instrument path needed to produce the feasible
% counterfactual macro responses.
hold on
jbfill(1:IRF_hor_plot, (scale * results.ib_cnfctl_lb(1:IRF_hor_plot))', ...
    (scale * results.ib_cnfctl_ub(1:IRF_hor_plot))', colors.lblue, colors.lblue, 0, 1);
plot(1:IRF_hor_plot, scale * results.ib_z(1:IRF_hor_plot), ':', ...
    'Color', colors.dgrey, 'LineWidth', 4)
plot(1:IRF_hor_plot, scale * results.ib_cnfctl_med(1:IRF_hor_plot), ...
    'Color', colors.blue, 'LineWidth', 4)
plot_comparison_line(opts, 'ib_cnfctl_med', IRF_hor_plot, scale, colors);
if is_target_panel(results, 'ib')
    yline(0, '--', 'Color', colors.black, 'LineWidth', 4)
else
    yline(0, '--', 'Color', colors.black, 'LineWidth', 1)
end
y_lim = compute_padded_ylim( ...
    scale * results.ib_cnfctl_lb(1:IRF_hor_plot), ...
    scale * results.ib_cnfctl_ub(1:IRF_hor_plot), ...
    scale * results.ib_cnfctl_med(1:IRF_hor_plot), ...
    scale * results.ib_z(1:IRF_hor_plot), ...
    comparison_series(opts, 'ib_cnfctl_med', IRF_hor_plot, scale));
xlim([1 IRF_hor_plot])
ylim(y_lim)
title('Interest Rate', 'Interpreter', 'latex', 'FontSize', 22)
if isfield(results, 'instrument_label') && ~isempty(results.instrument_label)
    title(results.instrument_label, 'Interpreter', 'latex', 'FontSize', 22)
end
xlabel('Horizon', 'Interpreter', 'latex', 'FontSize', 18)
if has_legend_target(results)
    add_counterfactual_legend(colors, true, short_target_label(results.target_label), ...
        has_comparison(opts), opts.comparison_label);
else
    add_counterfactual_legend(colors, false, '', has_comparison(opts), opts.comparison_label);
end
grid on
hold off

set(fig, 'PaperPositionMode', 'auto');

export_figure(fig, figure_name);
close(fig)

end

function add_counterfactual_legend(colors, include_target, target_label, include_comparison, comparison_label)

% Use proxy handles in the active axis and place the legend in a dedicated
% bottom band. This keeps long target-rule descriptions away from tick
% labels and prevents clipping when the figure is included in the thesis.
h_leg_base = plot(nan, nan, ':', 'Color', colors.dgrey, 'LineWidth', 4);
h_leg_cf = plot(nan, nan, '-', 'Color', colors.blue, 'LineWidth', 4);
handles = [h_leg_base, h_leg_cf];
labels = {'Historical baseline', 'Feasible counterfactual'};

if include_target
    h_leg_target = plot(nan, nan, '--', 'Color', colors.black, 'LineWidth', 4);
    handles = [handles, h_leg_target];
    labels = [labels, {target_label}];
end

if include_comparison
    h_leg_comparison = plot(nan, nan, '-', 'Color', colors.comparison, 'LineWidth', 2.5);
    handles = [handles, h_leg_comparison];
    labels = [labels, {comparison_label}];
end

if numel(labels) > 3
    legend_width = 0.60;
    legend_height = 0.105;
    legend_columns = 2;
    legend_bottom = 0.005;
    legend_font_size = 13;
else
    legend_width = 0.68;
    legend_height = 0.075;
    legend_columns = numel(labels);
    legend_bottom = 0.035;
    legend_font_size = 14;
end
legend_left = (1 - legend_width) / 2;
lgd = legend(handles, labels, ...
    'Orientation', 'horizontal', ...
    'NumColumns', legend_columns, ...
    'FontSize', legend_font_size, ...
    'Interpreter', 'latex', ...
    'Box', 'on');
set(lgd, 'Units', 'normalized', ...
    'Position', [legend_left legend_bottom legend_width legend_height]);

end

function plot_comparison_line(opts, field_name, IRF_hor_plot, scale, colors)

values = comparison_series(opts, field_name, IRF_hor_plot, scale);
if ~isempty(values)
    plot(1:IRF_hor_plot, values, '-', 'Color', colors.comparison, 'LineWidth', 2.5);
end

end

function values = comparison_series(opts, field_name, IRF_hor_plot, scale)

values = [];
if ~has_comparison(opts)
    return
end
comparison = opts.comparison_result;
if ~isfield(comparison, field_name)
    error('Comparison result is missing field %s.', field_name);
end
series = comparison.(field_name);
if numel(series) < IRF_hor_plot
    error('Comparison result field %s is shorter than the plotted horizon.', field_name);
end
values = scale * series(1:IRF_hor_plot);

end

function tf = has_comparison(opts)

tf = isfield(opts, 'comparison_result') && ~isempty(opts.comparison_result);

end

function tf = has_legend_target(results)

tf = isfield(results, 'pi_cnfctl_target_med') || ...
    (isfield(results, 'rule') && isfield(results.rule, 'target_panel'));

end

function tf = is_target_panel(results, panel_name)

tf = isfield(results, 'rule') && isfield(results.rule, 'target_panel') && ...
    strcmp(char(results.rule.target_panel), panel_name);

end

function label = short_target_label(target_label)

% Keep the legend readable at manuscript scale while preserving the
% economic content of the plotted reference line.
label = char(target_label);
label = strrep(label, 'Rule-Implied ', '');
label = strrep(label, 'Rule-implied ', '');
label = strrep(label, 'Reference Line', 'reference');
label = strrep(label, 'Target', 'target');

end

function cfg = get_cfg(opts)

% Use the caller-provided config when present so the same counterfactual
% code can serve the baseline and the extension.
if isfield(opts, 'cfg') && isstruct(opts.cfg) && isfield(opts.cfg, 'empirics_root')
    cfg = opts.cfg;
else
    cfg = startup_thesis();
end

end

function write_implementation_error_figure(results, figure_name)

IRF_hor_plot = min(30, results.T);
scale = 1;

colors.black = [0 0 0];
colors.blue = [22/255 90/255 138/255];
colors.lblue = 0.25 * colors.blue + 0.75 * [1 1 1];

fig = figure('Color', 'w');
set(fig, 'Position', [100 100 1000 520]);

% This plot shows the remaining rule residual after the feasible
% counterfactual has been constructed; it is not total macro damage.
hold on
jbfill(1:IRF_hor_plot, (scale * results.rule_error_ub(1:IRF_hor_plot))', ...
    (scale * results.rule_error_lb(1:IRF_hor_plot))', colors.lblue, colors.lblue, 0, 1);
plot(1:IRF_hor_plot, scale * results.rule_error_med(1:IRF_hor_plot), ...
    'Color', colors.blue, 'LineWidth', 4)
yline(0, '--', 'Color', colors.black, 'LineWidth', 1.5)
y_lim = compute_padded_ylim( ...
    scale * results.rule_error_lb(1:IRF_hor_plot), ...
    scale * results.rule_error_ub(1:IRF_hor_plot), ...
    scale * results.rule_error_med(1:IRF_hor_plot));
xlim([1 IRF_hor_plot])
ylim(y_lim)
xlabel('Horizon', 'Interpreter', 'latex', 'FontSize', 18)
ylabel('\% Points', 'Interpreter', 'latex', 'FontSize', 18)
set(gca, 'FontSize', 14)
set(gca, 'TickLabelInterpreter', 'latex')
set(gca, 'Position', [0.10 0.18 0.86 0.76])
grid on
hold off

export_figure(fig, figure_name);
close(fig)

end

function figure_name = default_figure_name(cfg, rule_name)

% Map each retained rule into the canonical figure stem used in the thesis.
switch lower(rule_name)
    case 'ngdp_growth'
        stem = 'figure_main_ngdp_growth';
    case 'ngdp_level'
        stem = 'figure_appendix_ngdp_level';
    case 'strict_it'
        stem = 'figure_main_strict_it';
    case 'real_growth_stabilization'
        stem = 'figure_appendix_real_growth_stabilization';
    case 'interest_rate_peg'
        stem = 'figure_appendix_interest_rate_peg';
    otherwise
        stem = ['figure_' lower(rule_name)];
end

figure_name = fullfile(cfg.pc_results, stem);

end

function values = conditional_target(results, IRF_hor_plot, scale)

% Include the exact-target reference line in the y-axis range only when it
% exists for the requested rule.
if isfield(results, 'pi_cnfctl_target_med')
    values = scale * results.pi_cnfctl_target_med(1:IRF_hor_plot);
else
    values = [];
end

end

function y_lim = compute_padded_ylim(varargin)

% Build one readable axis range from every line or band drawn in a panel.
values = [];
for i_arg = 1:nargin
    values = [values; varargin{i_arg}(:)]; %#ok<AGROW>
end

values = values(isfinite(values));
max_abs = max(abs([values; 0]));
if ~isfinite(max_abs) || max_abs == 0
    max_abs = 0.1;
end

pad = max(0.05, 0.15 * max_abs);
y_lim = [-max_abs - pad, max_abs + pad];

end

function value = get_opt(opts, field_name, default_value)

% Reuse a passed-in option or fall back to the pipeline default.
if isfield(opts, field_name) && ~isempty(opts.(field_name))
    value = opts.(field_name);
else
    value = default_value;
end

end

function export_figure(fig_handle, figure_name)

export_thesis_figure(fig_handle, figure_name);

end
