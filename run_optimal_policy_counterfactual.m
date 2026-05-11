function results = run_optimal_policy_counterfactual(cfg, opts)

% Purpose: construct the finite-span optimal-policy counterfactual under the
% same oil path, policy span, and maintained quadratic loss as the retained
% thesis rule comparisons.
% Inputs: release config and optional paths.
% Outputs: optimal-policy result object and thesis-visible figure.

if nargin < 2 || isempty(opts)
    opts = struct();
end

opts = fill_default_opts(cfg, opts);

oil_data = load(opts.oil_results_file, 'IS_oil_var');
mp_data = load(opts.mp_results_file);

policy_shocks = cell(numel(opts.policy_shock_fields), 1);
for i_shock = 1:numel(opts.policy_shock_fields)
    field_name = opts.policy_shock_fields{i_shock};
    if ~isfield(mp_data, field_name)
        error('Missing policy-shock object "%s" in %s.', field_name, opts.mp_results_file);
    end
    policy_shocks{i_shock} = mp_data.(field_name);
end

disp('I am constructing the finite-span optimal-policy counterfactual.')
results = get_optpol(oil_data.IS_oil_var, policy_shocks{:});
results.policy_span_name = opts.policy_span_name;
results.figure_name = opts.figure_name;

if opts.write_figures
    write_optimal_policy_figure(results, opts.figure_name);
end

disp('Done!')

end

function opts = fill_default_opts(cfg, opts)

opts = set_default(opts, 'oil_results_file', fullfile(cfg.var_results, 'IS_oil_var.mat'));
opts = set_default(opts, 'mp_results_file', fullfile(cfg.var_results, 'IS_mp_base.mat'));
opts = set_default(opts, 'policy_shock_fields', {'IS_1', 'IS_2'});
opts = set_default(opts, 'policy_span_name', 'GK_RR');
opts = set_default(opts, 'figure_name', fullfile(cfg.pc_results, 'figure_main_optimal_policy'));
opts = set_default(opts, 'write_figures', true);

end

function opts = set_default(opts, field_name, value)

if ~isfield(opts, field_name) || isempty(opts.(field_name))
    opts.(field_name) = value;
end

end

function write_optimal_policy_figure(optpol, figure_name)

% Match the McKay-Wolf optimal-policy presentation: show the baseline
% response and the finite-span optimal-policy counterfactual as the object
% of interest, rather than overlaying the rule-menu comparison.
IRF_hor_plot = min(30, optpol.T);

colors.black = [0 0 0];
colors.dgrey = [130/255 130/255 130/255];
colors.blue = [22/255 90/255 138/255];
colors.lblue = 0.25 * colors.blue + 0.75 * [1 1 1];

bottom_margin = 0.24;
top_margin = 0.13;
plot_height = 1 - bottom_margin - top_margin;
left_margin = 0.075;
right_margin = 0.035;
gapsize = 0.055;
plotwidth = (1 - left_margin - right_margin - 2 * gapsize) / 3;
left_pos = [left_margin, left_margin + gapsize + plotwidth, ...
    left_margin + 2 * gapsize + 2 * plotwidth];

fig = figure('Color', 'w');
set(fig, 'Position', [100 100 2200 950]);

plot_panel(1, left_pos(1), bottom_margin, plotwidth, plot_height, ...
    optpol.y_z(1:IRF_hor_plot), ...
    optpol.y_cnfctl_med(1:IRF_hor_plot), optpol.y_cnfctl_lb(1:IRF_hor_plot), ...
    optpol.y_cnfctl_ub(1:IRF_hor_plot), colors, 'Real GDP Growth', true);

plot_panel(2, left_pos(2), bottom_margin, plotwidth, plot_height, ...
    optpol.pi_z(1:IRF_hor_plot), ...
    optpol.pi_cnfctl_med(1:IRF_hor_plot), optpol.pi_cnfctl_lb(1:IRF_hor_plot), ...
    optpol.pi_cnfctl_ub(1:IRF_hor_plot), colors, 'Inflation', false);

instrument_title = 'Interest Rate';
if isfield(optpol, 'instrument_label') && ~isempty(optpol.instrument_label)
    instrument_title = optpol.instrument_label;
end
plot_panel(3, left_pos(3), bottom_margin, plotwidth, plot_height, ...
    optpol.ib_z(1:IRF_hor_plot), ...
    optpol.ib_cnfctl_med(1:IRF_hor_plot), optpol.ib_cnfctl_lb(1:IRF_hor_plot), ...
    optpol.ib_cnfctl_ub(1:IRF_hor_plot), colors, instrument_title, false);

add_optimal_policy_legend(fig, colors);

set(fig, 'PaperPositionMode', 'auto');
export_figure(fig, figure_name);
close(fig)

end

function add_optimal_policy_legend(fig, colors)

labels = {'Historical baseline', 'Finite-span optimal policy'};
styles = {':', '-'};
legend_colors = {colors.dgrey, colors.blue};
x0 = [0.310, 0.535];
text_width = [0.170, 0.210];

line_y = 0.075;
text_y = 0.045;
line_width = 0.030;
text_gap = 0.010;
for i_item = 1:numel(labels)
    annotation(fig, 'line', [x0(i_item), x0(i_item) + line_width], [line_y, line_y], ...
        'LineStyle', styles{i_item}, ...
        'Color', legend_colors{i_item}, ...
        'LineWidth', 4);
    annotation(fig, 'textbox', ...
        [x0(i_item) + line_width + text_gap, text_y, text_width(i_item), 0.050], ...
        'String', labels{i_item}, ...
        'Interpreter', 'latex', ...
        'FontSize', 12, ...
        'EdgeColor', 'none', ...
        'FitBoxToText', 'on');
end

end

function plot_panel(panel_id, left_pos, bottom_margin, plotwidth, plot_height, ...
    baseline, opt_med, opt_lb, opt_ub, colors, panel_title, include_ylabel)

subplot(1, 3, panel_id)
set(gca, 'FontSize', 16)
set(gca, 'TickLabelInterpreter', 'latex')
set(gca, 'Position', [left_pos bottom_margin plotwidth plot_height])
disable_axes_toolbar(gca);
hold on
hor = 1:numel(baseline);
jbfill(hor, opt_lb(:)', opt_ub(:)', colors.lblue, colors.lblue, 0, 1);
plot(hor, baseline, ':', 'Color', colors.dgrey, 'LineWidth', 4)
plot(hor, opt_med, 'Color', colors.blue, 'LineWidth', 4)
yline(0, '--', 'Color', colors.black, 'LineWidth', 1)
xlim([1 numel(baseline)])
ylim(compute_padded_ylim_local(baseline, opt_med, opt_lb, opt_ub))
title(panel_title, 'Interpreter', 'latex', 'FontSize', 22)
xlabel('Horizon', 'Interpreter', 'latex', 'FontSize', 18)
if include_ylabel
    ylabel('\% Points', 'Interpreter', 'latex', 'FontSize', 18)
end
grid on
hold off

end

function y_lim = compute_padded_ylim_local(varargin)

values = [];
for i_arg = 1:nargin
    this_value = varargin{i_arg};
    values = [values; this_value(:)]; %#ok<AGROW>
end
values = values(isfinite(values));
if isempty(values)
    y_lim = [-1 1];
    return
end

lo = min(values);
hi = max(values);
span = hi - lo;
if span <= 0
    span = max(abs([lo hi]));
end
if span <= 0
    span = 1;
end
padding = 0.12 * span;
y_lim = [lo - padding, hi + padding];
if y_lim(1) > 0
    y_lim(1) = 0;
end
if y_lim(2) < 0
    y_lim(2) = 0;
end

end

function disable_axes_toolbar(ax)

if exist('disableDefaultInteractivity', 'file') == 2
    disableDefaultInteractivity(ax);
end
if isprop(ax, 'Toolbar') && ~isempty(ax.Toolbar)
    ax.Toolbar.Visible = 'off';
end

end

function export_figure(fig_handle, figure_name)

export_thesis_figure(fig_handle, figure_name);

end
