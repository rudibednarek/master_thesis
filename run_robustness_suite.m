function outputs = run_robustness_suite()

% Purpose: run the compact robustness battery used in the
% thesis robustness chapter.
% Outputs: every robustness LaTeX table imported by the thesis.

orig_dir = pwd;
cleanup = onCleanup(@() cd(orig_dir)); %#ok<NASGU>

cfg = startup_thesis();
outdir = cfg.pc_results;
outputs = struct();
outputs.lag_selection = run_lag_selection_audit(8);

rules = {'ngdp_growth', 'strict_it'};
specs = define_robustness_specs();

rule_rows = struct([]);
h2_rows = struct([]);
var_diag_rows = struct([]);
optimal_rows = struct([]);

outputs.specs = specs;
outputs.results = struct();

for i_spec = 1:numel(specs)
    spec = specs(i_spec);
    fprintf('Running robustness specification %d/%d: %s\n', ...
        i_spec, numel(specs), spec.spec_label);
    bundle = estimate_spec_bundle(cfg, spec, rules);
    outputs.results.(spec.spec_id) = bundle;

    for i_rule = 1:numel(rules)
        rule_name = rules{i_rule};
        result = bundle.rule_results.(rule_name);
        rule_rows = append_struct(rule_rows, make_rule_row(spec, rule_name, result));
    end

    h2_rows = append_struct(h2_rows, make_h2_row(spec, bundle.rule_results));
    optimal_rows = append_struct(optimal_rows, make_optimal_policy_row(spec, bundle.optimal_policy));
    var_diag_rows = append_var_diag_rows(var_diag_rows, spec, bundle); %#ok<AGROW>
end

rule_menu = struct2table(rule_rows);
h2_table = struct2table(h2_rows);
var_diagnostics = struct2table(var_diag_rows);
optimal_policy = struct2table(optimal_rows);

write_policy_span_tex(rule_menu, optimal_policy, h2_table, ...
    fullfile(outdir, 'table_robustness_policy_span.tex'));
write_post1988_common_sample_tex(rule_menu, optimal_policy, h2_table, ...
    fullfile(outdir, 'table_robustness_post1988_common_sample.tex'));
write_lag_results_tex(rule_menu, optimal_policy, h2_table, ...
    fullfile(outdir, 'table_robustness_lag_results.tex'));
write_deterministic_terms_tex(rule_menu, optimal_policy, h2_table, ...
    fullfile(outdir, 'table_robustness_deterministic_terms.tex'));
write_diagnostics_tex(var_diagnostics, ...
    fullfile(outdir, 'table_robustness_diagnostics.tex'));

outputs.rule_menu = rule_menu;
outputs.h2_table = h2_table;
outputs.var_diagnostics = var_diagnostics;
outputs.optimal_policy = optimal_policy;

fprintf('Robustness suite completed. Outputs written to %s\n', outdir);

end

function specs = define_robustness_specs()

base_oil = struct('constant', 2, 'n_lags', 3);
base_mp = struct('constant', 2, 'n_lags', 4);
alt_mp = struct('constant', 2, 'n_lags', 4, ...
    'shock_1_field', 'ad', ...
    'shock_2_field', 'mar_svariv', ...
    'shock_1_label', 'Aruoba-Drechsel Shock', ...
    'shock_2_label', 'MAR Shock', ...
    'figure_title', 'Appendix Monetary-Policy Shock IRFs', ...
    'model_label', 'Alternative monetary-policy VAR', ...
    'row_order', [2 1]);

specs = repmat(blank_spec(), 11, 1);
specs(1) = make_spec('headline', 'Design baseline', 'Headline GK--RR', ...
    'GK--RR span, 1975Q1--2007Q4, fixed-window zero-fill', ...
    base_oil, base_mp, 'GK_RR', ...
    'Preferred design; all other rows perturb this main specification.');
specs(2) = make_spec('alt_span', 'Policy span', 'AD/MAR span', ...
    'Re-estimate monetary-policy VAR with Aruoba--Drechsel and Miranda-Agrippino--Ricco (MAR) shocks', ...
    base_oil, alt_mp, 'AD_MAR', ...
    'Policy-shock span changes under the same fixed-window zero-fill rule.');
specs(3) = make_spec('post1988_common_sample', 'Missing shocks', 'Post-1988 common sample', ...
    'Start both oil and monetary-policy VARs in 1988Q4 so no policy shocks are zero-filled', ...
    with_sample_start(base_oil, 1988.75), with_sample_start(base_mp, 1988.75), 'GK_RR', ...
    'Also changes the oil-shock sample window.');
specs(4) = make_spec('oil_lag_2', 'Lag choice', 'Oil lag p=2', ...
    'Oil VAR p=2, monetary-policy VAR p=4', ...
    struct('constant', 2, 'n_lags', 2), base_mp, 'GK_RR', ...
    'Local lag check.');
specs(5) = make_spec('oil_lag_4', 'Lag choice', 'Oil lag p=4', ...
    'Oil VAR p=4, monetary-policy VAR p=4', ...
    struct('constant', 2, 'n_lags', 4), base_mp, 'GK_RR', ...
    'Local lag check.');
specs(6) = make_spec('mp_lag_3', 'Lag choice', 'Policy lag p=3', ...
    'Oil VAR p=3, monetary-policy VAR p=3', ...
    base_oil, struct('constant', 2, 'n_lags', 3), 'GK_RR', ...
    'Local lag check.');
specs(7) = make_spec('mp_lag_5', 'Lag choice', 'Policy lag p=5', ...
    'Oil VAR p=3, monetary-policy VAR p=5', ...
    base_oil, struct('constant', 2, 'n_lags', 5), 'GK_RR', ...
    'Local lag check.');
specs(8) = make_spec('aic_lag_stress', 'Lag choice', 'AIC lag stress', ...
    'Oil VAR p=4, monetary-policy VAR p=7', ...
    struct('constant', 2, 'n_lags', 4), struct('constant', 2, 'n_lags', 7), 'GK_RR', ...
    'Criterion-based high-lag stress test.');
specs(9) = make_spec('bic_lag_stress', 'Lag choice', 'BIC lag stress', ...
    'Oil VAR p=1, monetary-policy VAR p=1', ...
    struct('constant', 2, 'n_lags', 1), struct('constant', 2, 'n_lags', 1), 'GK_RR', ...
    'Criterion-based low-lag stress test.');
specs(10) = make_spec('intercept_only', 'Deterministic terms', 'Intercept-only VARs', ...
    'Remove the linear trend from both VAR systems', ...
    struct('constant', 1, 'n_lags', 3), struct('constant', 1, 'n_lags', 4), 'GK_RR', ...
    'Deterministic terms changed in both VARs.');
specs(11) = make_spec('quadratic_trend', 'Deterministic terms', 'Quadratic-trend VARs', ...
    'Add a quadratic deterministic trend to both VAR systems', ...
    struct('constant', 3, 'n_lags', 3), struct('constant', 3, 'n_lags', 4), 'GK_RR', ...
    'Richer deterministic terms added in both VARs.');

end

function spec = blank_spec()

spec = struct('spec_id', "", 'margin', "", 'spec_label', "", 'variant', "", ...
    'oil_opts', struct(), 'mp_opts', struct(), 'policy_span_name', "", 'caveat', "");

end

function spec = make_spec(spec_id, margin, spec_label, variant, oil_opts, mp_opts, policy_span_name, caveat)

spec = blank_spec();
spec.spec_id = string(spec_id);
spec.margin = string(margin);
spec.spec_label = string(spec_label);
spec.variant = string(variant);
spec.oil_opts = oil_opts;
spec.mp_opts = mp_opts;
spec.policy_span_name = string(policy_span_name);
spec.caveat = string(caveat);

end

function opts = with_sample_start(opts, sample_start)

opts.sample_start = sample_start;

end

function bundle = estimate_spec_bundle(cfg, spec, rules)

% Match the saved headline order: monetary-policy VAR first, then oil VAR.
rng(cfg.rng_seed, 'twister');
[IS_1, IS_2, mp_model] = estimate_mp_var(cfg, spec.mp_opts);
[IS_oil_var, oil_model] = estimate_oil_var(cfg, spec.oil_opts);

rule_results = struct();
for i_rule = 1:numel(rules)
    rule_name = rules{i_rule};
    rule = set_cnfctl_rule(rule_name, size(IS_oil_var.IRF_OLS, 1));
    result = get_cnfctl(rule, IS_oil_var, IS_1, IS_2);
    result.loss = compute_quadratic_loss(result);
    result.spec_id = spec.spec_id;
    result.policy_span_name = spec.policy_span_name;
    rule_results.(rule_name) = result;
end
optimal_policy = get_optpol(IS_oil_var, IS_1, IS_2);
optimal_policy.spec_id = spec.spec_id;
optimal_policy.policy_span_name = spec.policy_span_name;

bundle = struct();
bundle.spec = spec;
bundle.IS_1 = IS_1;
bundle.IS_2 = IS_2;
bundle.IS_oil_var = IS_oil_var;
bundle.mp_model = mp_model;
bundle.oil_model = oil_model;
bundle.rule_results = rule_results;
bundle.optimal_policy = optimal_policy;

end

function row = make_rule_row(spec, rule_name, result)

row = struct();
row.spec_id = spec.spec_id;
row.margin = spec.margin;
row.spec_label = spec.spec_label;
row.variant = spec.variant;
row.rule_name = string(rule_name);
row.rule_label = string(result.rule_label);
row.loss_ratio_draw_med = result.loss.loss_ratio_draw_med;
row.loss_ratio_draw_lb = result.loss.loss_ratio_draw_lb;
row.loss_ratio_draw_ub = result.loss.loss_ratio_draw_ub;
row.baseline_loss = result.loss.baseline_loss;
row.cf_loss_draw_med = result.loss.cf_loss_draw_med;

end

function row = make_optimal_policy_row(spec, result)

row = struct();
row.spec_id = spec.spec_id;
row.margin = spec.margin;
row.spec_label = spec.spec_label;
row.variant = spec.variant;
row.loss_ratio_draw_med = result.loss.loss_ratio_draw_med;
row.loss_ratio_draw_lb = result.loss.loss_ratio_draw_lb;
row.loss_ratio_draw_ub = result.loss.loss_ratio_draw_ub;
row.baseline_loss = result.loss.baseline_loss;
row.cf_loss_draw_med = result.loss.cf_loss_draw_med;

end

function row = make_h2_row(spec, rule_results)

row = struct();
row.spec_id = spec.spec_id;
row.margin = spec.margin;
row.spec_label = spec.spec_label;
row.variant = spec.variant;
row.ngdp_draw_med_ratio = rule_results.ngdp_growth.loss.loss_ratio_draw_med;
row.strict_it_draw_med_ratio = rule_results.strict_it.loss.loss_ratio_draw_med;
row.h2_preserved = string(classify_h2(row));

end

function verdict = classify_h2(row)

if row.ngdp_draw_med_ratio < row.strict_it_draw_med_ratio
    verdict = 'Yes';
else
    verdict = 'No';
end

end

function rows = append_var_diag_rows(rows, spec, bundle)

rows = append_struct(rows, make_var_diag_row(spec, 'Oil VAR', bundle.oil_model, NaN, NaN));
rows = append_struct(rows, make_var_diag_row(spec, 'Monetary-policy VAR', bundle.mp_model, ...
    get_field_default(bundle.mp_model, 'zero_filled_shock_1_obs', NaN), ...
    get_field_default(bundle.mp_model, 'zero_filled_shock_2_obs', NaN)));

end

function row = make_var_diag_row(spec, block_label, model_info, zero_1, zero_2)

row = struct();
row.spec_id = spec.spec_id;
row.spec_label = spec.spec_label;
row.var_block = string(block_label);
row.sample_start = string(format_quarter(model_info.sample_info.effective_start));
row.sample_end = string(format_quarter(model_info.sample_info.effective_end));
row.usable_obs = model_info.T;
row.n_lags = model_info.n_lags;
row.deterministic_terms = string(format_deterministic_terms(model_info.constant));
row.root_modulus = compute_companion_root_modulus(model_info);
row.portmanteau_p_8 = lookup_portmanteau_p(model_info, 8);
row.portmanteau_p_12 = lookup_portmanteau_p(model_info, 12);
row.zero_filled_shock_1_obs = zero_1;
row.zero_filled_shock_2_obs = zero_2;

end

function write_policy_span_tex(rule_menu, optimal_policy, h2_table, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

spec_ids = ["headline", "alt_span"];
fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Policy-Span Robustness}\n');
fprintf(fid, '\\label{tab:robustness_policy_span}\n');
fprintf(fid, '\\scriptsize\n');
fprintf(fid, '\\setlength{\\tabcolsep}{3.5pt}\n');
fprintf(fid, '\\renewcommand{\\arraystretch}{1.08}\n');
fprintf(fid, '\\begin{tabularx}{\\textwidth}{>{\\raggedright\\arraybackslash}p{0.21\\textwidth} >{\\raggedright\\arraybackslash}X c c c c c}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Specification & Policy-shock span & NGDP loss & Strict inflation loss & Optimal loss & H1 & H2 \\\\\n');
fprintf(fid, '\\midrule\n');
for i_spec = 1:numel(spec_ids)
    spec_id = spec_ids(i_spec);
    ngdp = select_rule_row(rule_menu, spec_id, "ngdp_growth");
    strict = select_rule_row(rule_menu, spec_id, "strict_it");
    opt = select_optimal_row(optimal_policy, spec_id);
    h2 = select_h2_row(h2_table, spec_id);
    fprintf(fid, '%s & %s & %.3f & %.3f & %.3f & %s & %s \\\\\n', ...
        robustness_spec_label(spec_id), policy_span_label(spec_id), ...
        ngdp.loss_ratio_draw_med(1), strict.loss_ratio_draw_med(1), ...
        opt.loss_ratio_draw_med(1), yes_no(ngdp.loss_ratio_draw_med(1) < 1), ...
        char(h2.h2_preserved(1)));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabularx}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: H1 is marked as surviving when the NGDP-growth loss ratio is below one. H2 is marked as surviving when the NGDP-growth loss ratio is below the strict-inflation-targeting loss ratio.\\\\\n');
fprintf(fid, '\\end{table}\n');

end

function write_post1988_common_sample_tex(rule_menu, optimal_policy, h2_table, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

spec_ids = ["headline", "post1988_common_sample"];
fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Post-1988 Common-Sample Robustness}\n');
fprintf(fid, '\\label{tab:robustness_post1988_common_sample}\n');
fprintf(fid, '\\scriptsize\n');
fprintf(fid, '\\setlength{\\tabcolsep}{3.5pt}\n');
fprintf(fid, '\\renewcommand{\\arraystretch}{1.08}\n');
fprintf(fid, '\\begin{tabularx}{\\textwidth}{>{\\raggedright\\arraybackslash}p{0.20\\textwidth} >{\\raggedright\\arraybackslash}p{0.21\\textwidth} >{\\raggedright\\arraybackslash}X c c c c c}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Specification & Sample window in both VARs & Policy-shock treatment & NGDP loss & Strict inflation loss & Optimal loss & H1 & H2 \\\\\n');
fprintf(fid, '\\midrule\n');
for i_spec = 1:numel(spec_ids)
    spec_id = spec_ids(i_spec);
    ngdp = select_rule_row(rule_menu, spec_id, "ngdp_growth");
    strict = select_rule_row(rule_menu, spec_id, "strict_it");
    opt = select_optimal_row(optimal_policy, spec_id);
    h2 = select_h2_row(h2_table, spec_id);
    fprintf(fid, '%s & %s & %s & %.3f & %.3f & %.3f & %s & %s \\\\\n', ...
        robustness_spec_label(spec_id), sample_window_label(spec_id), ...
        policy_shock_treatment_label(spec_id), ngdp.loss_ratio_draw_med(1), ...
        strict.loss_ratio_draw_med(1), opt.loss_ratio_draw_med(1), ...
        yes_no(ngdp.loss_ratio_draw_med(1) < 1), char(h2.h2_preserved(1)));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabularx}\n');
fprintf(fid, '\\end{table}\n');

end

function write_lag_results_tex(rule_menu, optimal_policy, h2_table, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

spec_ids = ["headline", "oil_lag_2", "oil_lag_4", "mp_lag_3", ...
    "mp_lag_5", "aic_lag_stress", "bic_lag_stress"];
fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Lag-Selection Robustness}\n');
fprintf(fid, '\\label{tab:robustness_lag_results}\n');
fprintf(fid, '\\scriptsize\n');
fprintf(fid, '\\setlength{\\tabcolsep}{3.5pt}\n');
fprintf(fid, '\\renewcommand{\\arraystretch}{1.08}\n');
fprintf(fid, '\\begin{tabularx}{\\textwidth}{>{\\raggedright\\arraybackslash}p{0.16\\textwidth} c c >{\\raggedright\\arraybackslash}X c c c c c}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Specification & Oil $p$ & Policy $p$ & Change & NGDP loss & Strict inflation loss & Optimal loss & H1 & H2 \\\\\n');
fprintf(fid, '\\midrule\n');
for i_spec = 1:numel(spec_ids)
    spec_id = spec_ids(i_spec);
    ngdp = select_rule_row(rule_menu, spec_id, "ngdp_growth");
    strict = select_rule_row(rule_menu, spec_id, "strict_it");
    opt = select_optimal_row(optimal_policy, spec_id);
    h2 = select_h2_row(h2_table, spec_id);
    fprintf(fid, '%s & %.0f & %.0f & %s & %.3f & %.3f & %.3f & %s & %s \\\\\n', ...
        robustness_spec_label(spec_id), oil_lag_label(spec_id), mp_lag_label(spec_id), ...
        lag_change_label(spec_id), ngdp.loss_ratio_draw_med(1), strict.loss_ratio_draw_med(1), ...
        opt.loss_ratio_draw_med(1), yes_no(ngdp.loss_ratio_draw_med(1) < 1), ...
        char(h2.h2_preserved(1)));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabularx}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: The first four checks alter one lag order at a time around the main $(3,4)$ lag pair. The final two rows apply criterion-based lag choices from Table~\\ref{tab:robustness_lag_selection}. Hypothesis verdicts follow the same loss-ratio rules as Table~\\ref{tab:robustness_policy_span}.\\\\\n');
fprintf(fid, '\\end{table}\n');

end

function write_deterministic_terms_tex(rule_menu, optimal_policy, h2_table, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

spec_ids = ["headline", "intercept_only", "quadratic_trend"];
fprintf(fid, '\\begin{landscape}\n');
fprintf(fid, '\\begin{table}[p]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Deterministic-Term Robustness}\n');
fprintf(fid, '\\label{tab:robustness_deterministic_terms}\n');
fprintf(fid, '\\small\n');
fprintf(fid, '\\setlength{\\tabcolsep}{4.0pt}\n');
fprintf(fid, '\\renewcommand{\\arraystretch}{1.08}\n');
fprintf(fid, '\\begin{tabularx}{\\linewidth}{>{\\raggedright\\arraybackslash}p{3.4cm} >{\\raggedright\\arraybackslash}p{5.0cm} >{\\raggedright\\arraybackslash}X c c c c c}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Specification & Deterministic terms in both VARs & Change & NGDP loss & Strict inflation loss & Optimal loss & H1 & H2 \\\\\n');
fprintf(fid, '\\midrule\n');
for i_spec = 1:numel(spec_ids)
    spec_id = spec_ids(i_spec);
    ngdp = select_rule_row(rule_menu, spec_id, "ngdp_growth");
    strict = select_rule_row(rule_menu, spec_id, "strict_it");
    opt = select_optimal_row(optimal_policy, spec_id);
    h2 = select_h2_row(h2_table, spec_id);
    fprintf(fid, '%s & %s & %s & %.3f & %.3f & %.3f & %s & %s \\\\\n', ...
        robustness_spec_label(spec_id), deterministic_terms_label(spec_id), ...
        deterministic_change_label(spec_id), ngdp.loss_ratio_draw_med(1), ...
        strict.loss_ratio_draw_med(1), opt.loss_ratio_draw_med(1), ...
        yes_no(ngdp.loss_ratio_draw_med(1) < 1), char(h2.h2_preserved(1)));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabularx}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: Loss entries are normalized by the historical oil-shock response path inside each deterministic-term specification. Hypothesis verdicts follow the same loss-ratio rules as Table~\\ref{tab:robustness_policy_span}.\\\\\n');
fprintf(fid, '\\end{table}\n');
fprintf(fid, '\\end{landscape}\n');

end

function write_diagnostics_tex(var_diag, tex_file)

fid = fopen(tex_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{VAR Diagnostics}\n');
fprintf(fid, '\\label{tab:appendix_robustness_var_diagnostics}\n');
fprintf(fid, '\\scriptsize\n');
fprintf(fid, '\\resizebox{\\textwidth}{!}{%%\n');
fprintf(fid, '\\begin{tabular}{llcccccc}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Specification & VAR & Sample & Lag & Root & $Q(8)$ & $Q(12)$ & Zero fill \\\\\n');
fprintf(fid, '\\midrule\n');
for i_row = 1:height(var_diag)
    fprintf(fid, '%s & %s & %s--%s & %.0f & %.3f & %s & %s & %s \\\\\n', ...
        latex_escape(var_diag.spec_label(i_row)), latex_escape(var_diag.var_block(i_row)), ...
        latex_escape(var_diag.sample_start(i_row)), latex_escape(var_diag.sample_end(i_row)), ...
        var_diag.n_lags(i_row), var_diag.root_modulus(i_row), ...
        format_pvalue(var_diag.portmanteau_p_8(i_row)), format_pvalue(var_diag.portmanteau_p_12(i_row)), ...
        format_zero_fill(var_diag.zero_filled_shock_1_obs(i_row), var_diag.zero_filled_shock_2_obs(i_row)));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: Zero-fill entries report the two policy-shock columns. Oil-VAR rows have no policy-shock zero-fill. $Q(8)$ and $Q(12)$ are portmanteau p-values for residual serial correlation up to 8 and 12 lags, respectively.\\\\\n');
fprintf(fid, '\\end{table}\n');

end

function row = select_optimal_row(optimal_policy, spec_id)

idx = optimal_policy.spec_id == spec_id;
row = optimal_policy(idx, :);

end

function row = select_h2_row(h2_table, spec_id)

idx = h2_table.spec_id == spec_id;
row = h2_table(idx, :);

end

function label = robustness_spec_label(spec_id)

switch char(spec_id)
    case 'headline'
        label = 'Headline GK--RR';
    case 'alt_span'
        label = 'AD/MAR span';
    case 'post1988_common_sample'
        label = 'Post-1988 common sample';
    case 'oil_lag_2'
        label = 'Oil lag $p=2$';
    case 'oil_lag_4'
        label = 'Oil lag $p=4$';
    case 'mp_lag_3'
        label = 'Policy lag $p=3$';
    case 'mp_lag_5'
        label = 'Policy lag $p=5$';
    case 'aic_lag_stress'
        label = 'AIC lag stress';
    case 'bic_lag_stress'
        label = 'BIC lag stress';
    case 'intercept_only'
        label = 'Intercept-only VARs';
    case 'quadratic_trend'
        label = 'Quadratic-trend VARs';
    otherwise
        label = char(spec_id);
end

end

function label = policy_span_label(spec_id)

if spec_id == "alt_span"
    label = 'Aruoba--Drechsel and Miranda-Agrippino--Ricco';
else
    label = 'Gertler--Karadi and Romer--Romer';
end

end

function label = sample_window_label(spec_id)

if spec_id == "post1988_common_sample"
    label = '1988Q4--2007Q4';
else
    label = '1975Q1--2007Q4';
end

end

function label = policy_shock_treatment_label(spec_id)

if spec_id == "post1988_common_sample"
    label = 'GK--RR observed, no zero-filled policy-shock observations.';
else
    label = 'Fixed-window treatment with 55 zero-filled GK quarters.';
end

end

function value = oil_lag_label(spec_id)

switch char(spec_id)
    case {'oil_lag_4', 'aic_lag_stress'}
        value = 4;
    case 'bic_lag_stress'
        value = 1;
    case 'oil_lag_2'
        value = 2;
    otherwise
        value = 3;
end

end

function value = mp_lag_label(spec_id)

switch char(spec_id)
    case 'mp_lag_3'
        value = 3;
    case 'mp_lag_5'
        value = 5;
    case 'aic_lag_stress'
        value = 7;
    case 'bic_lag_stress'
        value = 1;
    otherwise
        value = 4;
end

end

function label = lag_change_label(spec_id)

switch char(spec_id)
    case 'headline'
        label = 'n.a.';
    case 'oil_lag_2'
        label = 'Re-estimate only the oil VAR with one fewer lag.';
    case 'oil_lag_4'
        label = 'Re-estimate only the oil VAR with one additional lag.';
    case 'mp_lag_3'
        label = 'Re-estimate only the monetary-policy VAR with one fewer lag.';
    case 'mp_lag_5'
        label = 'Re-estimate only the monetary-policy VAR with one additional lag.';
    case 'aic_lag_stress'
        label = 'Use the AIC-selected high-lag pair.';
    case 'bic_lag_stress'
        label = 'Use the BIC-selected low-lag pair.';
    otherwise
        label = '';
end

end

function label = deterministic_terms_label(spec_id)

switch char(spec_id)
    case 'intercept_only'
        label = 'Intercept only.';
    case 'quadratic_trend'
        label = 'Intercept, linear trend, and quadratic trend.';
    otherwise
        label = 'Intercept and linear trend.';
end

end

function label = deterministic_change_label(spec_id)

switch char(spec_id)
    case 'intercept_only'
        label = 'Remove the linear trend from the oil and monetary-policy VARs.';
    case 'quadratic_trend'
        label = 'Add a quadratic trend to the oil and monetary-policy VARs.';
    otherwise
        label = 'Main specification.';
end

end

function row = select_rule_row(rule_menu, spec_id, rule_name)

idx = rule_menu.spec_id == spec_id & rule_menu.rule_name == rule_name;
row = rule_menu(idx, :);

end

function rows = append_struct(rows, row)

if isempty(rows)
    rows = row;
else
    rows(end + 1) = row; %#ok<AGROW>
end

end

function value = compute_companion_root_modulus(model_info)

companion = zeros(model_info.n_y * model_info.n_lags);
companion(1:model_info.n_y, 1:model_info.n_y * model_info.n_lags) = ...
    model_info.B_OLS(1:model_info.n_y * model_info.n_lags, :)';
if model_info.n_lags > 1
    companion(model_info.n_y + 1:end, 1:end - model_info.n_y) = ...
        eye(model_info.n_y * (model_info.n_lags - 1));
end
value = max(abs(eig(companion)));

end

function value = lookup_portmanteau_p(model_info, lag_horizon)

value = NaN;
for i_stat = 1:numel(model_info.portmanteau)
    if model_info.portmanteau(i_stat).lag == lag_horizon
        value = model_info.portmanteau(i_stat).p_value;
        return
    end
end

end

function value = get_field_default(s, field_name, default_value)

if isfield(s, field_name)
    value = s.(field_name);
else
    value = default_value;
end

end

function label = format_quarter(date_value)

year_part = floor(date_value);
quarter_idx = round((date_value - year_part) * 4) + 1;
label = sprintf('%dQ%d', year_part, quarter_idx);

end

function label = format_deterministic_terms(constant)

if constant == 2
    label = 'intercept + linear trend';
elseif constant == 3
    label = 'intercept + linear + quadratic trend';
elseif constant == 1
    label = 'intercept only';
else
    label = 'none';
end

end

function text = yes_no(value)

if value
    text = 'Yes';
else
    text = 'No';
end

end

function text = format_zero_fill(z1, z2)

if ~isfinite(z1) && ~isfinite(z2)
    text = '--';
else
    text = sprintf('%.0f / %.0f', z1, z2);
end

end

function text = format_pvalue(value)

if ~isfinite(value)
    text = 'NaN';
elseif value < 0.001
    text = '<0.001';
else
    text = sprintf('%.3f', value);
end

end

function out = latex_escape(value)

out = char(value);
out = strrep(out, '\', '\textbackslash{}');
out = strrep(out, '&', '\&');
out = strrep(out, '%', '\%');
out = strrep(out, '_', '\_');
out = strrep(out, '#', '\#');
out = strrep(out, '$', '\$');

end
