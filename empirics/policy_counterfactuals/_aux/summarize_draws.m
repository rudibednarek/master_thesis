function stats = summarize_draws(draws)

% Purpose: summarize a matrix of posterior draws row by row.
% Inputs: T-by-n_draw matrix.
% Outputs: row-wise median, 16th percentile, and 84th percentile.

stats = struct();
% Report the same three posterior summaries used throughout the thesis
% figures: median, 16th percentile, and 84th percentile.
stats.med = compute_quantile(draws, 0.5);
stats.lb = compute_quantile(draws, 0.16);
stats.ub = compute_quantile(draws, 0.84);

end

function out = compute_quantile(draws, q)

% Match the McKay-Wolf replication convention: summarize all draws directly.

T = size(draws, 1);
out = NaN(T, 1);
% Summarize each horizon separately because every row is one horizon across
% posterior draws.
for t = 1:T
    out(t) = quantile(draws(t, :), q);
end

end
