function outputs = plot_mp_irfs(varargin)

% Purpose: export one combined monetary-policy IRF figure for the thesis.
% Inputs: optional struct selecting which saved MP VAR object to load and
% how to label the figure.
% Outputs: one combined PNG/PDF IRF figure.
% McKay-Wolf implementation link: combines the information McKay-Wolf show for the policy
% shocks before constructing counterfactuals.

user_opts = get_user_opts(varargin{:});
base_cfg = get_base_cfg(user_opts);
opts = fill_default_opts(base_cfg, user_opts);
cfg = opts.cfg;

% Always plot from the saved MAT file so the figure and the stored results
% cannot drift apart.
if ~exist(opts.mat_file, 'file')
    error('Requested MP VAR object is missing: %s', opts.mat_file);
end

load(opts.mat_file, 'IS_1', 'IS_2');

% Decide which shock goes in the top and bottom row of the combined figure.
row_order = opts.row_order;
if isempty(row_order)
    if isfield(IS_1, 'row_order') && ~isempty(IS_1.row_order)
        row_order = IS_1.row_order;
    else
        row_order = [2 1];
    end
end

shock_objs = {IS_1, IS_2};
top_obj = shock_objs{row_order(1)};
bottom_obj = shock_objs{row_order(2)};
top_label = pick_label(top_obj, opts.row_labels, 1);
bottom_label = pick_label(bottom_obj, opts.row_labels, 2);
figure_title = opts.figure_title;
% Fall back to the title stored in the saved shock object when the caller
% does not override it.
if isempty(figure_title) && isfield(IS_1, 'figure_title')
    figure_title = IS_1.figure_title;
end

outputs = struct();
outputs.joint_png = [opts.figure_stem '.png'];

% One combined figure makes it easy to compare the two policy shocks side
% by side on the same variable-specific scale.
write_mp_irf_joint_figure(top_obj, bottom_obj, top_label, bottom_label, figure_title, opts.figure_stem);

fprintf('Monetary-policy IRF figures written to %s\n', cfg.var_results);

end

function write_mp_irf_joint_figure(IS_top, IS_bottom, top_label, bottom_label, figure_title, figure_name)

IRF_hor_plot = min(30, min(size(IS_top.IRF_med, 1), size(IS_bottom.IRF_med, 1)));
colors.black = [0 0 0];
colors.earth = [161/255 88/255 54/255];
colors.learth = 0.25 * colors.earth + 0.75 * [1 1 1];
instrument_label = 'Interest Rate';
% Use whichever saved shock object carries the instrument label so the
% figure can switch cleanly from funds rate to shadow rate.
if isfield(IS_top, 'instrument_label') && ~isempty(IS_top.instrument_label)
    instrument_label = IS_top.instrument_label;
elseif isfield(IS_bottom, 'instrument_label') && ~isempty(IS_bottom.instrument_label)
    instrument_label = IS_bottom.instrument_label;
end
series_names = {'Real GDP Growth', 'Inflation', instrument_label};

y_lims = cell(1, 3);
% Compute one y-axis range per column using both rows, so the two shocks
% are directly comparable variable by variable.
for i_var = 1:3
    lb_joint = [IS_top.IRF_lb(1:IRF_hor_plot, i_var); IS_bottom.IRF_lb(1:IRF_hor_plot, i_var)];
    ub_joint = [IS_top.IRF_ub(1:IRF_hor_plot, i_var); IS_bottom.IRF_ub(1:IRF_hor_plot, i_var)];
    med_joint = [IS_top.IRF_med(1:IRF_hor_plot, i_var); IS_bottom.IRF_med(1:IRF_hor_plot, i_var)];
    y_lims{i_var} = compute_padded_ylim(lb_joint, ub_joint, med_joint);
end

fig = figure('Color', 'w', 'ToolBar', 'none', 'MenuBar', 'none');
set(fig, 'Position', [100 100 2200 1350]);
t = tiledlayout(fig, 2, 3, 'Padding', 'compact', 'TileSpacing', 'compact');

% Use one common scale per column so the RR and GK rows are directly
% comparable variable by variable.
plot_joint_row(IS_top, 1, top_label);
plot_joint_row(IS_bottom, 2, bottom_label);

sgtitle(t, figure_title, 'Interpreter', 'latex', 'FontSize', 24);
set(fig, 'PaperPositionMode', 'auto');
export_figure(fig, figure_name);
close(fig)

    function plot_joint_row(IS_obj, row_id, row_label)
        % Plot one shock across the three macro panels.
        for i_var = 1:3
            ax = nexttile(t, (row_id - 1) * 3 + i_var);
            set(ax, 'FontSize', 15, 'TickLabelInterpreter', 'latex');

            med = IS_obj.IRF_med(1:IRF_hor_plot, i_var);
            lb = IS_obj.IRF_lb(1:IRF_hor_plot, i_var);
            ub = IS_obj.IRF_ub(1:IRF_hor_plot, i_var);

            % Show the posterior median and 16th-84th percentile band.
            hold(ax, 'on')
            jbfill(1:IRF_hor_plot, ub', lb', colors.learth, colors.learth, 0, 1);
            plot(ax, 1:IRF_hor_plot, med, 'Color', colors.earth, 'LineWidth', 3.5);
            yline(ax, 0, '--', 'Color', colors.black, 'LineWidth', 1.3);
            xlim(ax, [1 IRF_hor_plot]);
            ylim(ax, y_lims{i_var});
            if row_id == 1
                title(ax, series_names{i_var}, 'Interpreter', 'latex', 'FontSize', 21);
            end
            if row_id == 2
                xlabel(ax, 'Horizon', 'Interpreter', 'latex', 'FontSize', 17);
            end
            if i_var == 1
                ylabel(ax, '\% Points', 'Interpreter', 'latex', 'FontSize', 17);
                text(ax, 0.03, 0.92, row_label, 'Units', 'normalized', ...
                    'Interpreter', 'latex', 'FontSize', 16, 'FontWeight', 'bold', ...
                    'HorizontalAlignment', 'left', 'VerticalAlignment', 'top', ...
                    'BackgroundColor', [1 1 1], 'Margin', 2);
            end
            grid(ax, 'on');
            hold(ax, 'off')
        end
    end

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

% Keep every plotting choice overrideable so the same function can export
% baseline, appendix, and extension figures.
opts.cfg = get_opt(user_opts, 'cfg', cfg);
opts.mat_file = get_opt(user_opts, 'mat_file', fullfile(cfg.var_results, 'IS_mp_base.mat'));
opts.figure_stem = get_opt(user_opts, 'figure_stem', fullfile(cfg.var_results, 'figure_mp_joint'));
opts.figure_title = get_opt(user_opts, 'figure_title', 'Baseline Monetary-Policy Shock IRFs');
opts.row_labels = get_opt(user_opts, 'row_labels', {});
opts.row_order = get_opt(user_opts, 'row_order', [2 1]);

end

function label = pick_label(IS_obj, override_labels, idx)

% Prefer an explicit override, then the saved shock label, then a generic
% fallback.
if ~isempty(override_labels) && numel(override_labels) >= idx && ~isempty(override_labels{idx})
    label = override_labels{idx};
elseif isfield(IS_obj, 'shock_label') && ~isempty(IS_obj.shock_label)
    label = IS_obj.shock_label;
else
    label = sprintf('Shock %d', idx);
end

end

function value = get_opt(opts, field_name, default_value)

if isfield(opts, field_name) && ~isempty(opts.(field_name))
    value = opts.(field_name);
else
    value = default_value;
end

end

function y_lim = compute_padded_ylim(lb, ub, med)

% Add a small margin so confidence bands do not touch the frame.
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
