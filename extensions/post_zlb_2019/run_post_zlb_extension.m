function outputs = run_post_zlb_extension()

% Purpose: reproduce the thesis-visible post-ZLB Swanson extension.
% Inputs: frozen 2019Q2 Swanson/shadow-rate dataset.
% Outputs: the seven appendix objects imported by Masters_Thesis.tex plus
% the two MAT intermediates needed to audit the extension.
% McKay-Wolf step: the oil VAR and monetary-policy VAR are rebuilt first;
% counterfactuals then use the same get_cnfctl/get_optpol machinery as the
% baseline release.

orig_dir = pwd;
cleanup = onCleanup(@() cd(orig_dir)); %#ok<NASGU>

cfg = startup_thesis_2019();

oil_file = fullfile(cfg.var_results, 'IS_oil_var_post_zlb_2019.mat');
fg_target_file = fullfile(cfg.var_results, 'IS_mp_post_zlb_2019_fg_target.mat');

% Always rebuild the extension intermediates from the frozen input. The oil
% block mirrors the baseline oil-news VAR but uses the Wu-Xia shadow rate as
% the instrument in the longer post-ZLB sample.
run_oil_var_post_zlb_2019(cfg);

% The retained extension span uses Swanson forward-guidance and target
% factors. LSAP and alternative orderings are not part of this release.
[IS_1, IS_2, model_info] = estimate_mp_var_swanson_2019(cfg, struct( ...
    'model_label', 'Post-ZLB 2019Q2 Swanson FG-Target monetary-policy VAR'));
save(fg_target_file, 'IS_1', 'IS_2', 'model_info');

plot_mp_irfs_swanson_2019(struct( ...
    'cfg', cfg, ...
    'mat_file', fg_target_file, ...
    'figure_stem', fullfile(cfg.var_results, 'figure_post_zlb_2019_mp_joint_fg_target'), ...
    'figure_title', 'Post-ZLB 2019Q2 Swanson FG-Target Monetary-Policy Shock IRFs'));

common_opts = struct( ...
    'cfg', cfg, ...
    'oil_results_file', oil_file, ...
    'mp_results_file', fg_target_file, ...
    'policy_span_name', 'Swanson_FG_Target', ...
    'write_implementation_error', false);

outputs = struct();
outputs.ngdp_growth = run_oil_var_cnfctl('ngdp_growth', ...
    fullfile(cfg.pc_results, 'figure_post_zlb_2019_fg_target_ngdp_growth'), common_opts);
outputs.strict_it = run_oil_var_cnfctl('strict_it', ...
    fullfile(cfg.pc_results, 'figure_post_zlb_2019_fg_target_strict_it'), common_opts);

outputs.optimal_policy = run_optimal_policy_counterfactual(cfg, struct( ...
    'oil_results_file', oil_file, ...
    'mp_results_file', fg_target_file, ...
    'policy_shock_fields', {{'IS_1', 'IS_2'}}, ...
    'policy_span_name', 'Swanson_FG_Target', ...
    'figure_name', fullfile(cfg.pc_results, 'figure_post_zlb_2019_fg_target_optimal_policy')));

core_table = build_fg_target_core_table(outputs.ngdp_growth, outputs.strict_it, outputs.optimal_policy);
write_fg_target_core_table_tex(core_table, ...
    fullfile(cfg.pc_results, 'table_post_zlb_2019_fg_target_core_comparison.tex'));
outputs.core_table = core_table;

fprintf('Post-ZLB Swanson FG-target extension completed.\n');

end

function tbl = build_fg_target_core_table(ngdp_growth, strict_it, optimal_policy)

tbl = table( ...
    ["historical"; "ngdp_growth"; "strict_it"; "finite_span_optimal_policy"], ...
    ["Historical response path"; "NGDP growth targeting"; "Strict inflation targeting"; "Optimal Policy"], ...
    [1; ngdp_growth.loss.loss_ratio_draw_med; strict_it.loss.loss_ratio_draw_med; optimal_policy.loss.loss_ratio_draw_med], ...
    [NaN; ngdp_growth.loss.loss_ratio_draw_lb; strict_it.loss.loss_ratio_draw_lb; optimal_policy.loss.loss_ratio_draw_lb], ...
    [NaN; ngdp_growth.loss.loss_ratio_draw_ub; strict_it.loss.loss_ratio_draw_ub; optimal_policy.loss.loss_ratio_draw_ub], ...
    [NaN; thesis_impl_err_max30(ngdp_growth); thesis_impl_err_max30(strict_it); NaN], ...
    [NaN; thesis_impl_err_settle(ngdp_growth); thesis_impl_err_settle(strict_it); NaN], ...
    ["historical_baseline"; "rule"; "rule"; "optimal_policy_counterfactual"], ...
    'VariableNames', {'object_id','object_label','loss_ratio_draw_med', ...
    'loss_ratio_draw_lb','loss_ratio_draw_ub','impl_err_max30','impl_err_settle_0p1','object_type'});

end

function write_fg_target_core_table_tex(tbl, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{2019Q2 Shadow-Rate Extension Core Comparison}\n');
fprintf(fid, '\\label{tab:appendix_post_zlb_core_comparison}\n');
fprintf(fid, '\\scriptsize\n');
fprintf(fid, '\\begin{tabular}{@{}lccccc@{}}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Object & Loss ratio & 16th--84th pct. & Loss change & Max err. & Below 0.1 by \\\\\n');
fprintf(fid, '\\midrule\n');
for i_row = 1:height(tbl)
    fprintf(fid, '%s & %s & %s & %s & %s & %s \\\\\n', ...
        char(tbl.object_label(i_row)), ...
        format_optional_number(tbl.loss_ratio_draw_med(i_row)), ...
        format_interval(tbl.loss_ratio_draw_lb(i_row), tbl.loss_ratio_draw_ub(i_row)), ...
        format_loss_change(tbl.loss_ratio_draw_med(i_row)), ...
        format_optional_number(tbl.impl_err_max30(i_row)), ...
        format_settle(tbl.impl_err_settle_0p1(i_row)));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: The table reports the retained two-shock 2019Q2 shadow-rate extension based on the Swanson forward-guidance and target factors. Loss ratios are relative to the extension historical oil-shock response path. The loss-change column translates the draw-median ratio into the percentage improvement or worsening relative to that historical baseline. Implementation-error columns apply only to rule counterfactuals. The optimal-policy row is a loss-minimizing optimal-policy counterfactual, not a rule residual.\\\\\n');
fprintf(fid, '\\end{table}\n');

end

function text = format_loss_change(ratio)

if ~isfinite(ratio)
    text = 'n.a.';
elseif abs(ratio - 1) < 1e-12
    text = '0.0\%';
elseif ratio < 1
    text = sprintf('%.1f\\%% lower', 100 * (1 - ratio));
else
    text = sprintf('%.1f\\%% higher', 100 * (ratio - 1));
end

end

function text = format_interval(lb, ub)

if ~isfinite(lb) || ~isfinite(ub)
    text = 'n.a.';
    return
end

text = sprintf('[%.3f, %.3f]', lb, ub);

end

function text = format_optional_number(value)

if isfinite(value)
    text = sprintf('%.3f', value);
else
    text = 'n.a.';
end

end

function text = format_settle(value)

if isfinite(value)
    text = sprintf('q%.0f', value);
else
    text = 'n.a.';
end

end
