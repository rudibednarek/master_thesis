function outputs = plot_oil_irfs(varargin)

% Purpose: export the baseline oil-news shock IRFs as the thesis-facing
% non-policy figure.
% Inputs: saved IS_oil_var.mat object.
% Outputs: the thesis-visible PNG figure.
% McKay-Wolf implementation link: thesis counterpart to plotting the non-policy
% shock before the counterfactual exercise.

user_opts = get_user_opts(varargin{:});
base_cfg = get_base_cfg(user_opts);
opts = fill_default_opts(base_cfg, user_opts);
cfg = opts.cfg;

% Plot from the saved oil-VAR object so the figure matches the stored
% estimation result exactly.
if ~exist(opts.mat_file, 'file')
    error('Requested oil VAR object is missing: %s', opts.mat_file);
end

load(opts.mat_file, 'IS_oil_var');

outputs = struct();
outputs.png = [opts.figure_stem '.png'];

% Export one three-panel oil-shock figure using the thesis non-counterfactual
% color palette.
write_oil_irf_figure(IS_oil_var, opts.shock_label, opts.figure_stem);

fprintf('Oil-shock IRF figure written to %s\n', cfg.var_results);

end

function write_oil_irf_figure(IS_obj, shock_label, figure_name)

IRF_hor_plot = min(30, size(IS_obj.IRF_med, 1));
bottom_margin = 0.22;
top_margin = 0.08;
plot_height = 1 - bottom_margin - top_margin;

colors.black = [0 0 0];
colors.earth = [161/255 88/255 54/255];
colors.learth = 0.25 * colors.earth + 0.75 * [1 1 1];

plotwidth = 0.27;
gapsize = 0.045;
gapsize_edges = (1 - 3 * plotwidth - 2 * gapsize) / 2;
left_pos = [gapsize_edges, gapsize_edges + gapsize + plotwidth, ...
    gapsize_edges + 2 * gapsize + 2 * plotwidth];

instrument_label = 'Interest Rate';
% Switch the third panel title automatically when the extension uses the
% shadow rate instead of the observed funds rate.
if isfield(IS_obj, 'instrument_label') && ~isempty(IS_obj.instrument_label)
    instrument_label = IS_obj.instrument_label;
end

series_names = {'Real GDP Growth', 'Inflation', instrument_label};

fig = figure('Color', 'w', 'ToolBar', 'none', 'MenuBar', 'none');
set(fig, 'Position', [100 100 2200 930]);

for i_var = 1:3
    % Plot each macro response on its own axis with its own scale.
    subplot(1, 3, i_var)
    set(gca, 'FontSize', 16)
    set(gca, 'TickLabelInterpreter', 'latex')
    set(gca, 'Position', [left_pos(i_var) bottom_margin plotwidth plot_height])

    med = squeeze(IS_obj.IRF_med(1:IRF_hor_plot, i_var, 1));
    lb = squeeze(IS_obj.IRF_lb(1:IRF_hor_plot, i_var, 1));
    ub = squeeze(IS_obj.IRF_ub(1:IRF_hor_plot, i_var, 1));
    y_lim = compute_padded_ylim(lb, ub, med);

    % The shaded band shows the central posterior uncertainty region.
    hold on
    jbfill(1:IRF_hor_plot, ub', lb', colors.learth, colors.learth, 0, 1);
    plot(1:IRF_hor_plot, med, 'Color', colors.earth, 'LineWidth', 4);
    yline(0, '--', 'Color', colors.black, 'LineWidth', 1.5)
    xlim([1 IRF_hor_plot])
    ylim(y_lim)
    title(series_names{i_var}, 'Interpreter', 'latex', 'FontSize', 22)
    xlabel('Horizon', 'Interpreter', 'latex', 'FontSize', 18)
    if i_var == 1
        ylabel('\% Points', 'Interpreter', 'latex', 'FontSize', 18)
    end
    grid on
    hold off
end

set(fig, 'PaperPositionMode', 'auto');

export_figure(fig, figure_name);
close(fig)

end

function y_lim = compute_padded_ylim(lb, ub, med)

% Keep the plot readable even when one response is very close to zero.
max_abs = max(abs([lb(:); ub(:); med(:); 0]));
if ~isfinite(max_abs) || max_abs == 0
    max_abs = 0.1;
end

pad = max(0.05, 0.15 * max_abs);
y_lim = [-max_abs - pad, max_abs + pad];

end

function export_figure(fig_handle, figure_name)

export_thesis_figure(fig_handle, figure_name);

end

function user_opts = get_user_opts(varargin)

if nargin >= 1 && ~isempty(varargin) && isstruct(varargin{1})
    user_opts = varargin{1};
else
    user_opts = struct();
end

end

function cfg = get_base_cfg(user_opts)

% Respect a caller-provided config so extension branches do not lose their
% own path state when they reuse the shared plotting code.
if isfield(user_opts, 'cfg') && isstruct(user_opts.cfg) && isfield(user_opts.cfg, 'var_results')
    cfg = user_opts.cfg;
else
    cfg = startup_thesis();
end

end

function opts = fill_default_opts(cfg, user_opts)

opts = struct();

% Defaults point to the baseline figure, but every path can be overridden
% by the appendix and extension wrappers.
opts.cfg = get_opt(user_opts, 'cfg', cfg);
opts.mat_file = get_opt(user_opts, 'mat_file', fullfile(cfg.var_results, 'IS_oil_var.mat'));
opts.figure_stem = get_opt(user_opts, 'figure_stem', fullfile(cfg.var_results, 'figure_oil_var'));
opts.shock_label = get_opt(user_opts, 'shock_label', 'K{\"a}nzig Oil-News Shock');

end

function value = get_opt(opts, field_name, default_value)

if isfield(opts, field_name) && ~isempty(opts.(field_name))
    value = opts.(field_name);
else
    value = default_value;
end

end
