function outputs = run_data_audit()

% Purpose: document the frozen runtime CSV file, export
% thesis-ready data tables and figures, and document the retained data
% contract without changing the canonical inputs.
% Inputs: frozen runtime dataset.
% Outputs: the thesis-imported data tables and the main VAR-input
% figure.

cfg = startup_thesis();

required_columns = {'date', 'ffr', 'lpcom', 'rr_3', 'mp1_tc', ...
    'kanzig_oil_news_qavg', 'rgdp_bea', ...
    'gdpdef_bea', 'ad', 'mar_svariv'};
data = load_thesis_data(cfg.datafile, struct( ...
    'required_columns', {required_columns}, ...
    'sample_start', cfg.sample_start, ...
    'sample_end', cfg.sample_end, ...
    'contract_name', 'Baseline thesis dataset'));

baseline_idx = data.sample_idx;

outputs = struct();
outputs.main_descriptive = build_main_descriptive_table(data, baseline_idx);
outputs.data_construction = build_data_construction_table(data);

write_latex_main_descriptive(outputs.main_descriptive, fullfile(cfg.data_results, 'table_data_main_descriptive.tex'), data);
write_latex_data_construction(outputs.data_construction, fullfile(cfg.data_results, 'table_appendix_data_provenance.tex'));

write_var_input_figure(data, baseline_idx, fullfile(cfg.data_results, 'figure_data_main_var_inputs'));

fprintf('Baseline data audit completed.\n');

end

function summary_table = build_main_descriptive_table(data, baseline_idx)

labels = { ...
    'Real GDP growth $y_t$', ...
    'GDP-deflator inflation $\pi_t$', ...
    'Federal funds rate $i_t$', ...
    'Commodity-price control $p_t^{com}$', ...
    'K\"anzig oil-news shock $\varepsilon_t^o$', ...
    'Gertler--Karadi shock $\nu_t^{GK}$', ...
    'Romer--Romer shock $\nu_t^{RR}$'};

series = { ...
    data.rgdp_growth(baseline_idx), ...
    data.infl_gdpdef(baseline_idx), ...
    data.table.ffr(baseline_idx), ...
    data.table.lpcom(baseline_idx), ...
    data.table.kanzig_oil_news_qavg(baseline_idx), ...
    data.table.mp1_tc(baseline_idx), ...
    data.table.rr_3(baseline_idx)};

summary_table = build_descriptive_table(labels, series);

end

function data_construction_table = build_data_construction_table(data)

series_label = { ...
    'Real GDP growth $y_t$', ...
    'GDP-deflator inflation $\pi_t$', ...
    'Federal funds rate $i_t$', ...
    'Commodity-price control $p_t^{com}$', ...
    'K\"anzig oil-news shock $\varepsilon_t^o$', ...
    'Gertler--Karadi shock $\nu_t^{GK}$', ...
    'Romer--Romer shock $\nu_t^{RR}$', ...
    'Aruoba--Drechsel shock', ...
    'Miranda--Agrippino--Ricco shock'}';

use_in_thesis = { ...
    'Oil VAR outcome, policy VAR outcome, loss variable', ...
    'Oil VAR outcome, policy VAR outcome, loss variable', ...
    'Oil and policy VAR instrument', ...
    'Policy-VAR control', ...
    'Non-policy disturbance', ...
    'Monetary-policy shock span', ...
    'Monetary-policy shock span', ...
    'Robustness-only alternative policy span', ...
    'Robustness-only alternative policy span'}';

source_lineage = { ...
    'BEA real GDP via FRED \texttt{GDPC1} \citep{FREDGDPC1}', ...
    'BEA GDP deflator via FRED \texttt{GDPDEF} \citep{FREDGDPDEF}', ...
    'FRED \texttt{FEDFUNDS} \citep{FREDFEDFUNDS} via \citet{McKayWolf2023}', ...
    '\citet{Ramey2016} replication series \texttt{LPCOM} via \citet{McKayWolf2023}', ...
    'K\"anzig oil-news replication materials \citep{Kanzig2021,KanzigReplicationOilSupplyNews}', ...
    '\citet{Ramey2016} replication series \texttt{mp1\_tc} via \citet{McKayWolf2023}', ...
    'Updated Romer--Romer \texttt{resid\_full} \citep{RomerRomer2004,WielandYang2020,WielandOpenICPSR2021} via \citet{McKayWolf2023}', ...
    '\citet{AruobaDrechsel2022} replication lineage via \citet{McKayWolf2023}', ...
    '\citet{MirandaAgrippinoRicco2021} structural-VAR instrumental-variable posterior-median shock via \citet{McKayWolf2023}'}';

quarterly_treatment = { ...
    'Level series transformed to $y_t$', ...
    'Level series transformed to $\pi_t$', ...
    'Retained in levels and used in percent', ...
    'Retained as quarterly McKay--Wolf series; upstream construction averages monthly Ramey observations to quarter; used in log-level form', ...
    'Monthly observations averaged to quarter; not re-estimated or re-standardized', ...
    'Retained as quarterly McKay--Wolf series; upstream construction averages monthly Ramey observations to quarter; original units retained; early missing values are zero-filled only inside the monetary-policy VAR', ...
    'Retained in original quarterly units', ...
    'Retained as quarterly McKay--Wolf series; upstream construction averages monthly observations to quarter; original units retained; 31 early missing values are zero-filled only inside the robustness monetary-policy VAR', ...
    'Retained in original quarterly units; 20 early missing values are zero-filled only inside the robustness monetary-policy VAR'}';

data_construction_table = table(string(series_label), string(use_in_thesis), ...
    string(source_lineage), string(quarterly_treatment), ...
    'VariableNames', {'series_label', 'use_in_thesis', 'source_lineage', ...
    'quarterly_treatment'});

end

function summary_table = build_descriptive_table(labels, series)

n = numel(series);
N = zeros(n, 1);
Mean = NaN(n, 1);
StdDev = NaN(n, 1);
Min = NaN(n, 1);
Median = NaN(n, 1);
Max = NaN(n, 1);

for i_var = 1:n
    observed = series{i_var}(isfinite(series{i_var}));
    N(i_var) = numel(observed);
    Mean(i_var) = mean(observed);
    StdDev(i_var) = std(observed);
    Min(i_var) = min(observed);
    Median(i_var) = median(observed);
    Max(i_var) = max(observed);
end

summary_table = table(string(labels)', N, Mean, StdDev, Min, Median, Max, ...
    'VariableNames', {'variable_label', 'n_obs', 'mean', 'std_dev', ...
    'min', 'median', 'max'});

end

function write_latex_main_descriptive(tbl, output_file, data)

fid = fopen(output_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '\\begin{table}[htbp]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Descriptive Statistics}\n');
fprintf(fid, '\\label{tab:data_main_descriptive}\n');
fprintf(fid, '\\small\n');
fprintf(fid, '\\setlength{\\tabcolsep}{4.0pt}\n');
fprintf(fid, '\\begin{tabular}{lrrrrrr}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Variable & $N$ & Mean & Std. Dev. & Min & Median & Max \\\\\n');
fprintf(fid, '\\midrule\n');
for i_row = 1:height(tbl)
    fprintf(fid, '%s & %d & %s & %s & %s & %s & %s \\\\\n', ...
        tbl.variable_label(i_row), tbl.n_obs(i_row), fmt_num(tbl.mean(i_row), 3), ...
        fmt_num(tbl.std_dev(i_row), 3), fmt_num(tbl.min(i_row), 3), ...
        fmt_num(tbl.median(i_row), 3), fmt_num(tbl.max(i_row), 3));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabular}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: Statistics are computed over the fixed sample %s--%s. $N$ reports available observations before any estimation-stage zero-fill. Growth and inflation are annualized log differences in percent; extreme quarterly movements therefore appear as large annualized rates. The federal funds rate is reported in percent, the commodity-price control in log levels, and the shock series in their observed quarterly units.\n', ...
    data.sample_start_label, data.sample_end_label);
fprintf(fid, '\\end{table}\n');

end

function write_latex_data_construction(tbl, output_file)

fid = fopen(output_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, '\\begin{table}[p]\n');
fprintf(fid, '\\centering\n');
fprintf(fid, '\\caption{Data Construction and Source Lineage}\n');
fprintf(fid, '\\label{tab:data_construction}\n');
fprintf(fid, '\\scriptsize\n');
fprintf(fid, '\\setlength{\\tabcolsep}{2.8pt}\n');
fprintf(fid, '\\renewcommand{\\arraystretch}{1.05}\n');
fprintf(fid, '\\begin{tabularx}{\\textwidth}{>{\\raggedright\\arraybackslash}p{2.5cm} >{\\raggedright\\arraybackslash}p{2.8cm} >{\\raggedright\\arraybackslash}X >{\\raggedright\\arraybackslash}X}\n');
fprintf(fid, '\\toprule\n');
fprintf(fid, 'Series & Use in thesis & Source lineage & Quarterly treatment / transformation \\\\\n');
fprintf(fid, '\\midrule\n');
for i_row = 1:height(tbl)
    fprintf(fid, '%s & %s & %s & %s \\\\\n', ...
        tbl.series_label(i_row), tbl.use_in_thesis(i_row), ...
        tbl.source_lineage(i_row), tbl.quarterly_treatment(i_row));
end
fprintf(fid, '\\bottomrule\n');
fprintf(fid, '\\end{tabularx}\n');
fprintf(fid, '\\par\\smallskip\\noindent\\footnotesize Notes: The table consolidates the data inputs used by the main analysis and the robustness-only alternative policy span. Exact runtime column names, available-support ranges, and file-level construction details are reported in the replication package file \\texttt{DATA\\_CONSTRUCTION.md}.\n');
fprintf(fid, '\\end{table}\n');

end

function write_var_input_figure(data, baseline_idx, figure_name)

dates = data.date(baseline_idx);
line_color = [0.36 0.20 0.12];

fig = figure('Color', 'w', 'ToolBar', 'none', 'MenuBar', 'none', ...
    'Position', [100 100 1180 1080]);
t = tiledlayout(4, 2, 'TileSpacing', 'compact', 'Padding', 'compact');

nexttile(t, 1);
plot_series_panel(gca, dates, data.rgdp_growth(baseline_idx), ...
    'Real GDP growth', 'Annualized %', line_color, true);

nexttile(t, 2);
plot_series_panel(gca, dates, data.infl_gdpdef(baseline_idx), ...
    'GDP-deflator inflation', 'Annualized %', line_color, true);

nexttile(t, 3);
plot_series_panel(gca, dates, data.table.ffr(baseline_idx), ...
    'Federal funds rate', 'Percent', line_color, true);

nexttile(t, 4);
plot_series_panel(gca, dates, data.table.lpcom(baseline_idx), ...
    'Commodity-price control', 'Log level', line_color, false);

nexttile(t, 5);
plot_series_panel(gca, dates, data.table.kanzig_oil_news_qavg(baseline_idx), ...
    'Kanzig oil-news shock', 'Quarterly units', line_color, true);

nexttile(t, 6);
plot_series_panel(gca, dates, data.table.mp1_tc(baseline_idx), ...
    'Gertler--Karadi shock', 'Quarterly units', line_color, true);

nexttile(t, 7);
plot_series_panel(gca, dates, data.table.rr_3(baseline_idx), ...
    'Romer--Romer shock', 'Quarterly units', line_color, true);

nexttile(t, 8);
axis off

export_figure(fig, figure_name);
close(fig);

end

function plot_series_panel(ax, dates, series, panel_title, y_label, line_color, show_zero_line)

if nargin < 7
    show_zero_line = true;
end

plot(ax, dates, series, 'Color', line_color, 'LineWidth', 1.4);
if show_zero_line
    hold(ax, 'on');
    yline(ax, 0, ':', 'Color', [0.6 0.6 0.6], 'LineWidth', 0.9);
    hold(ax, 'off');
end

title(ax, panel_title, 'FontWeight', 'normal');
ylabel(ax, y_label);
xlim(ax, [dates(1) dates(end)]);
xticks(ax, 1975:5:2005);
xticklabels(ax, compose('%d', 1975:5:2005));
box(ax, 'off');
grid(ax, 'on');
ax.GridAlpha = 0.12;
ax.GridColor = [0 0 0];
ax.LineWidth = 0.8;

end

function label = available_range_label(date, series)

label = sprintf('%s--%s', first_nonmissing_label(date, series), last_nonmissing_label(date, series));

end

function label = first_nonmissing_label(date, series)

idx = find(isfinite(series), 1, 'first');
if numel(idx) == 0
    label = 'None';
else
    label = quarter_label(date(idx));
end

end

function label = last_nonmissing_label(date, series)

idx = find(isfinite(series), 1, 'last');
if numel(idx) == 0
    label = 'None';
else
    label = quarter_label(date(idx));
end

end

function label = quarter_label(date_value)

year_value = floor(date_value);
quarter_value = round((date_value - year_value) * 4) + 1;
label = sprintf('%dQ%d', year_value, quarter_value);

end

function export_figure(fig_handle, figure_name)

export_thesis_figure(fig_handle, figure_name);

end

function value = fmt_num(x, digits)

if ~isfinite(x)
    value = 'NaN';
else
    value = sprintf(['%0.', num2str(digits), 'f'], x);
end

end
