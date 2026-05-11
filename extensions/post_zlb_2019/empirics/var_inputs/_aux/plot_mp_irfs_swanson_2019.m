function outputs = plot_mp_irfs_swanson_2019(varargin)

% Purpose: export the Swanson monetary-policy IRF figure.
% Inputs: optional struct selecting the MAT file, figure stem, and labels.
% Outputs: PNG and PDF files with the saved Swanson policy-shock IRFs.

user_opts = get_user_opts(varargin{:});
cfg = get_cfg(user_opts);
opts = fill_default_opts(cfg, user_opts);

if ~exist(opts.mat_file, 'file')
    error('Requested Swanson MP VAR object is missing: %s', opts.mat_file);
end

mp_data = load(opts.mat_file);
shock_objs = collect_policy_shocks(mp_data, opts.mat_file);
outputs = struct();
outputs.joint_png = [opts.figure_stem '.png'];

write_swanson_joint_figure(shock_objs, opts.figure_title, opts.figure_stem);
fprintf('Swanson monetary-policy IRF figures written to %s\n', cfg.var_results);

end

function shock_objs = collect_policy_shocks(mp_data, mat_file)

shock_objs = {};
i_shock = 1;
while true
    field_name = sprintf('IS_%d', i_shock);
    if ~isfield(mp_data, field_name)
        break
    end
    if isempty(mp_data.(field_name))
        break
    end
    shock_objs{end + 1} = mp_data.(field_name); %#ok<AGROW>
    i_shock = i_shock + 1;
end

if isempty(shock_objs)
    error('No Swanson policy-shock objects IS_1, IS_2, ... found in %s.', mat_file);
end

end

function write_swanson_joint_figure(shock_objs, figure_title, figure_name)

IRF_hor_plot = 30;
for i_shock = 1:numel(shock_objs)
    IRF_hor_plot = min(IRF_hor_plot, size(shock_objs{i_shock}.IRF_med, 1));
end

colors.black = [0 0 0];
colors.earth = [161/255 88/255 54/255];
colors.learth = 0.25 * colors.earth + 0.75 * [1 1 1];

instrument_label = 'Shadow Rate';
if isfield(shock_objs{1}, 'instrument_label') && ~isempty(shock_objs{1}.instrument_label)
    instrument_label = shock_objs{1}.instrument_label;
end
series_names = {'Real GDP Growth', 'Inflation', instrument_label};

y_lims = cell(1, 3);
for i_var = 1:3
    lb_joint = [];
    ub_joint = [];
    med_joint = [];
    for i_shock = 1:numel(shock_objs)
        lb_joint = [lb_joint; shock_objs{i_shock}.IRF_lb(1:IRF_hor_plot, i_var)]; %#ok<AGROW>
        ub_joint = [ub_joint; shock_objs{i_shock}.IRF_ub(1:IRF_hor_plot, i_var)]; %#ok<AGROW>
        med_joint = [med_joint; shock_objs{i_shock}.IRF_med(1:IRF_hor_plot, i_var)]; %#ok<AGROW>
    end
    y_lims{i_var} = compute_padded_ylim(lb_joint, ub_joint, med_joint);
end

fig = figure('Color', 'w', 'ToolBar', 'none', 'MenuBar', 'none');
set(fig, 'Position', [100 100 2300 max(1150, 580 * numel(shock_objs))]);
t = tiledlayout(fig, numel(shock_objs), 3, 'Padding', 'compact', 'TileSpacing', 'compact');

for i_shock = 1:numel(shock_objs)
    plot_shock_row(shock_objs{i_shock}, i_shock);
end

sgtitle(t, figure_title, 'Interpreter', 'latex', 'FontSize', 25);
set(fig, 'PaperPositionMode', 'auto');
export_figure(fig, figure_name);
close(fig)

    function plot_shock_row(IS_obj, row_id)
        for i_var = 1:3
            ax = nexttile(t, (row_id - 1) * 3 + i_var);
            set(ax, 'FontSize', 14, 'TickLabelInterpreter', 'latex');

            med = IS_obj.IRF_med(1:IRF_hor_plot, i_var);
            lb = IS_obj.IRF_lb(1:IRF_hor_plot, i_var);
            ub = IS_obj.IRF_ub(1:IRF_hor_plot, i_var);

            hold(ax, 'on')
            jbfill(1:IRF_hor_plot, ub', lb', colors.learth, colors.learth, 0, 1);
            plot(ax, 1:IRF_hor_plot, med, 'Color', colors.earth, 'LineWidth', 3.5);
            yline(ax, 0, '--', 'Color', colors.black, 'LineWidth', 1.3);
            xlim(ax, [1 IRF_hor_plot]);
            ylim(ax, y_lims{i_var});
            if row_id == 1
                title(ax, series_names{i_var}, 'Interpreter', 'latex', 'FontSize', 20);
            end
            if row_id == numel(shock_objs)
                xlabel(ax, 'Horizon', 'Interpreter', 'latex', 'FontSize', 16);
            end
            if i_var == 1
                ylabel(ax, '\% Points', 'Interpreter', 'latex', 'FontSize', 16);
                text(ax, 0.03, 0.91, IS_obj.shock_label, 'Units', 'normalized', ...
                    'Interpreter', 'latex', 'FontSize', 15, 'FontWeight', 'bold', ...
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

function cfg = get_cfg(user_opts)

if isfield(user_opts, 'cfg') && isstruct(user_opts.cfg) && isfield(user_opts.cfg, 'var_results')
    cfg = user_opts.cfg;
else
    cfg = startup_thesis_2019();
end

end

function opts = fill_default_opts(cfg, user_opts)

opts = struct();
opts.mat_file = get_opt(user_opts, 'mat_file', fullfile(cfg.var_results, 'IS_mp_post_zlb_2019.mat'));
opts.figure_stem = get_opt(user_opts, 'figure_stem', fullfile(cfg.var_results, 'figure_post_zlb_2019_mp_joint'));
opts.figure_title = get_opt(user_opts, 'figure_title', 'Post-ZLB 2019Q2 Swanson Monetary-Policy Shock IRFs');

end

function value = get_opt(opts, field_name, default_value)

if isfield(opts, field_name) && ~isempty(opts.(field_name))
    value = opts.(field_name);
else
    value = default_value;
end

end

function y_lim = compute_padded_ylim(lb, ub, med)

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
