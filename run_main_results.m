function outputs = run_main_results()

% Purpose: reproduce the main-text rule menu used in the thesis.
% Inputs: frozen consolidated thesis dataset plus the baseline oil and monetary-policy
% VARs.
% Outputs: all non-robustness baseline thesis objects: data and VAR
% artifacts, main-rule figures, supporting-rule figures, the main rule
% comparison table, and the appendix supporting-rule loss table.
% McKay-Wolf implementation link: thesis counterpart to the main
% counterfactual run script.

orig_dir = pwd;
cleanup = onCleanup(@() cd(orig_dir)); %#ok<NASGU>

cfg = startup_thesis();
if ~exist(cfg.datafile, 'file')
    error('Frozen release input is missing: %s', cfg.datafile);
end

% Refresh the baseline data-audit outputs used by the thesis tables.
run_data_audit();
% Re-estimate the baseline VAR inputs first so the counterfactual always
% uses outputs consistent with the current frozen dataset.
run_vars();
% The main text compares the historical baseline with NGDP growth,
% strict inflation targeting, and the finite-span optimal-policy
% counterfactual under one common empirical design.
outputs = struct();
outputs.ngdp_growth = run_oil_var_cnfctl('ngdp_growth', ...
    fullfile(cfg.pc_results, 'figure_main_ngdp_growth'), struct());
outputs.strict_it = run_oil_var_cnfctl('strict_it', fullfile(cfg.pc_results, 'figure_main_strict_it'), struct( ...
    'write_implementation_error', false, ...
    'comparison_result', outputs.ngdp_growth, ...
    'comparison_label', 'NGDP-growth median'));
outputs.optimal_policy = run_optimal_policy_counterfactual(cfg, struct());

supporting_figure_opts = struct( ...
    'write_implementation_error', false);
outputs.ngdp_level = run_oil_var_cnfctl('ngdp_level', ...
    fullfile(cfg.pc_results, 'figure_appendix_ngdp_level'), supporting_figure_opts);
outputs.real_growth_stabilization = run_oil_var_cnfctl('real_growth_stabilization', ...
    fullfile(cfg.pc_results, 'figure_appendix_real_growth_stabilization'), supporting_figure_opts);
outputs.interest_rate_peg = run_oil_var_cnfctl('interest_rate_peg', ...
    fullfile(cfg.pc_results, 'figure_appendix_interest_rate_peg'), supporting_figure_opts);

outputs.rule_menu = build_rule_menu_table(outputs);
write_main_rule_menu_tex(outputs.rule_menu, ...
    fullfile(cfg.pc_results, 'table_main_rule_menu.tex'));
outputs.supporting_rule_loss = build_supporting_rule_loss_table(outputs);
write_supporting_rule_loss_tex(outputs.supporting_rule_loss, ...
    fullfile(cfg.pc_results, 'table_appendix_rule_loss_comparison.tex'));

fprintf('Main thesis results completed.\n');

end

function rule_menu = build_rule_menu_table(outputs)

% Collect the main comparison objects in one flat table for the
% manuscript's direct loss and implementation discussion.
rule_menu = table( ...
    ["Historical response path"; "NGDP growth targeting"; "Strict inflation targeting"; "Optimal Policy"], ...
    [1.0; outputs.ngdp_growth.loss.loss_ratio_draw_med; outputs.strict_it.loss.loss_ratio_draw_med; outputs.optimal_policy.loss.loss_ratio_draw_med], ...
    [NaN; outputs.ngdp_growth.loss.loss_ratio_draw_lb; outputs.strict_it.loss.loss_ratio_draw_lb; outputs.optimal_policy.loss.loss_ratio_draw_lb], ...
    [NaN; outputs.ngdp_growth.loss.loss_ratio_draw_ub; outputs.strict_it.loss.loss_ratio_draw_ub; outputs.optimal_policy.loss.loss_ratio_draw_ub], ...
    [NaN; compute_impl_err_max30(outputs.ngdp_growth); compute_impl_err_max30(outputs.strict_it); NaN], ...
    [NaN; compute_impl_err_settle(outputs.ngdp_growth); compute_impl_err_settle(outputs.strict_it); NaN], ...
    ["historical_baseline"; "rule"; "rule"; "optimal_policy_counterfactual"], ...
    'VariableNames', {'rule_label','loss_ratio_draw_med','loss_ratio_draw_lb', ...
    'loss_ratio_draw_ub','impl_err_max30','impl_err_settle_0p1','object_type'});

end

function supporting_rule_loss = build_supporting_rule_loss_table(outputs)

supporting_rule_loss = table( ...
    ["Historical response path"; "NGDP growth targeting"; "NGDP level targeting"; ...
     "Strict inflation targeting"; "Real-growth stabilization"; "Interest-rate peg"], ...
    [1.0; outputs.ngdp_growth.loss.loss_ratio_draw_med; ...
     outputs.ngdp_level.loss.loss_ratio_draw_med; ...
     outputs.strict_it.loss.loss_ratio_draw_med; ...
     outputs.real_growth_stabilization.loss.loss_ratio_draw_med; ...
     outputs.interest_rate_peg.loss.loss_ratio_draw_med], ...
    'VariableNames', {'rule_label','loss_ratio_draw_med'});

end

function write_main_rule_menu_tex(rule_menu, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Feasible Policy-Rule Comparison under the Maintained Loss Metric}\n');
fprintf(fid, '\\label{tab:main_rule_menu}\n');
fprintf(fid, '\\scriptsize\n');
fprintf(fid, '\\renewcommand{\\arraystretch}{1.03}\n');
fprintf(fid, '\\begin{tabular}{@{}lcccc@{}}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Rule & Draw-median loss ratio & 16th--84th pct. & Loss change vs.\\ history & Max impl.\\ error \\\\\n');
fprintf(fid, '\\midrule\n');
for i_row = 1:height(rule_menu)
    fprintf(fid, '%s & %.3f & %s & %s & %s \\\\\n', ...
        char(rule_menu.rule_label(i_row)), ...
        rule_menu.loss_ratio_draw_med(i_row), ...
        format_interval(rule_menu.loss_ratio_draw_lb(i_row), rule_menu.loss_ratio_draw_ub(i_row)), ...
        format_loss_change(rule_menu.loss_ratio_draw_med(i_row), rule_menu.object_type(i_row)), ...
        format_optional_number(rule_menu.impl_err_max30(i_row)));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: The loss column reports the posterior median of draw-level loss ratios relative to the historical response path. The interval column reports the corresponding 16th--84th percentile range. The loss-change column translates the draw-median ratio into the percentage improvement or worsening relative to the historical baseline. The implementation-error column reports the maximum absolute rule residual over the first thirty quarters for rule counterfactuals. It is not defined for the optimal-policy counterfactual because that object minimizes the maintained loss directly rather than approximating a rule residual.\\\\\n');
fprintf(fid, '\\end{table}\n');

end

function write_supporting_rule_loss_tex(tbl, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Supporting Rule Loss Comparison}\n');
fprintf(fid, '\\label{tab:appendix_rule_loss_comparison}\n');
fprintf(fid, '\\begin{tabular}{lc}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Rule & Draw-median loss ratio \\\\\n');
fprintf(fid, '\\midrule\n');
for i_row = 1:height(tbl)
    fprintf(fid, '%s & %.3f \\\\\n', char(tbl.rule_label(i_row)), tbl.loss_ratio_draw_med(i_row));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\end{table}\n');

end

function text = format_interval(lb, ub)

if isfinite(lb) && isfinite(ub)
    text = sprintf('[%.3f, %.3f]', lb, ub);
else
    text = 'n.a.';
end

end

function text = format_loss_change(ratio, object_type)

if object_type == "historical_baseline"
    text = '0.0\% (historical baseline)';
elseif ratio < 1
    text = sprintf('%.1f\\%% lower', 100 * (1 - ratio));
else
    text = sprintf('%.1f\\%% higher', 100 * (ratio - 1));
end

end

function text = format_optional_number(value)

if isfinite(value)
    text = sprintf('%.3f', value);
else
    text = 'n.a.';
end

end

function value = compute_impl_err_max30(results)

% Summarize the largest rule miss on the horizons discussed in the thesis.
h30 = min(30, numel(results.rule_error_med));
value = max(abs(results.rule_error_med(1:h30)));

end

function value = compute_impl_err_settle(results)

% Find the first horizon from which the rule miss stays economically small.
abs_err = abs(results.rule_error_med(:));
value = NaN;
for i_hor = 1:numel(abs_err)
    if all(abs_err(i_hor:end) < 0.1)
        value = i_hor;
        return
    end
end

end
