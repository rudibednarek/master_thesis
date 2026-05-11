clear; close all; clc;

% Purpose: create the optional stylized methodology illustration. These
% paths are teaching objects, not empirical IRFs or manifest outputs.

script_dir = fileparts(mfilename('fullpath'));
outdir = fullfile(script_dir, '_results');
outfile = fullfile(outdir, 'method_projection_illustration.pdf');

if ~exist(outdir, 'dir')
    mkdir(outdir);
end

% Stylized horizons. The first two horizons reproduce the numerical
% example in the text; the remaining entries are a smooth continuation.
h = (0:20)';

omegaCurrent_gN = 0.8 * exp(-0.95 * h) + 0.09 * exp(-((h - 6) / 4.2) .^ 2);
omegaNews_gN = 0.2 * exp(-0.35 * h) + 0.16 * exp(-((h - 3) / 4.0) .^ 2);
omegaCurrent_gN(1:2) = [0.8; 0.2];
omegaNews_gN(1:2) = [0.2; 0.3];

residual_gN = -0.045 * (1 - exp(-h / 3.5)) .* exp(-h / 8);
residual_gN(1:2) = 0;
gNA = -(omegaCurrent_gN + omegaNews_gN) + residual_gN;

% Historical oil-news response under the baseline policy environment:
% inflation rises, real GDP growth falls, and nominal GDP growth misses the
% zero target path.
piA = 0.30 * exp(-h / 5.0) + 0.06 * exp(-((h - 3) / 2.8) .^ 2);
piA(1:2) = [0.3; 0.3];
yA = gNA - piA;

% Stylized policy-shock response columns. With unit weights, their sum
% offsets the two-horizon numerical example exactly and leaves only the
% small smooth residual at later horizons.
omegaCurrent_y = 0.70 * omegaCurrent_gN;
omegaCurrent_pi = omegaCurrent_gN - omegaCurrent_y;
omegaNews_y = 0.55 * omegaNews_gN;
omegaNews_pi = omegaNews_gN - omegaNews_y;

yC = yA + omegaCurrent_y + omegaNews_y;
piC = piA + omegaCurrent_pi + omegaNews_pi;
gNC = gNA + omegaCurrent_gN + omegaNews_gN;

fig = figure('Color', 'w', 'Units', 'centimeters', ...
    'Position', [2 2 18 12], 'ToolBar', 'none', 'MenuBar', 'none');
tiledlayout(3, 4, 'TileSpacing', 'compact', 'Padding', 'loose');

colors.black = [0 0 0];
colors.gray = [130 130 130] / 255;
colors.gold = [196 174 120] / 255;
colors.blue = [116 158 178] / 255;
colors.lightgray = [0.72 0.72 0.72];

common_y_limits = [-2.0 1.0];
row_data = {
    yA, omegaCurrent_y, omegaNews_y, yC, '$y$', common_y_limits;
    piA, omegaCurrent_pi, omegaNews_pi, piC, '$\pi$', common_y_limits;
    gNA, omegaCurrent_gN, omegaNews_gN, gNC, '$g^N=y+\pi$', common_y_limits
};
column_titles = {'Oil-News Shock', 'Current Policy Shock', ...
    'Policy-News Shock', 'Counterfactual'};

for i_row = 1:3
    historical = row_data{i_row, 1};
    current_response = row_data{i_row, 2};
    news_response = row_data{i_row, 3};
    counterfactual = row_data{i_row, 4};
    row_label = row_data{i_row, 5};
    y_limits = row_data{i_row, 6};

    for i_col = 1:4
        nexttile;
        hold on;
        yline(0, ':', 'Color', colors.black, 'LineWidth', 0.8);

        if i_col == 1
            plot(h, historical, '-', 'Color', colors.gray, 'LineWidth', 3.0);
        elseif i_col == 2
            plot(h, current_response, '-', 'Color', colors.gold, 'LineWidth', 3.0);
        elseif i_col == 3
            plot(h, current_response, '--', 'Color', colors.gold, 'LineWidth', 2.4);
            plot(h, news_response, '-', 'Color', colors.gold, 'LineWidth', 3.0);
        else
            plot(h, historical, '--', 'Color', colors.lightgray, 'LineWidth', 2.4);
            plot(h, counterfactual, '-', 'Color', colors.blue, 'LineWidth', 3.0);
        end

        if i_row == 1
            title(column_titles{i_col}, 'Interpreter', 'latex', ...
                'FontSize', 12);
        end
        if i_col == 1
            ylabel(row_label, 'Interpreter', 'latex', 'FontSize', 13, ...
                'Rotation', 0, 'HorizontalAlignment', 'right');
        end
        if i_row == 3
            xlabel('Horizon', 'Interpreter', 'latex', 'FontSize', 10);
        end
        xlim([0 20]);
        ylim(y_limits);
        xticks([0 10 20]);
        grid on; box off;
        set(gca, 'TickLabelInterpreter', 'latex', 'FontSize', 9);
        hold off;
    end
end

set(fig, 'Renderer', 'painters');
drawnow;

try
    exportgraphics(fig, outfile, 'ContentType', 'vector', ...
        'BackgroundColor', 'white');
catch
    print(fig, outfile, '-dpdf', '-painters');
end

fprintf('Illustrative methodology figure written to %s\n', outfile);
