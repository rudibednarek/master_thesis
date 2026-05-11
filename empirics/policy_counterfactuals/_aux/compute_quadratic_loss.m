function loss = compute_quadratic_loss(results, pref_overrides)

% Purpose: evaluate the simple discounted quadratic loss for the baseline
% path and for the feasible counterfactual.
% Inputs: counterfactual result object produced by get_cnfctl.
% Outputs: loss levels, loss ratios, and draw-level posterior summaries.

if nargin < 2 || isempty(pref_overrides)
    pref_overrides = struct();
end

prefs = set_polpref(results.T, pref_overrides);

% Evaluate the historical oil-shock path under the fixed discounted loss.
baseline_pi_loss = results.pi_z' * prefs.W_pi * results.pi_z;
baseline_y_loss = results.y_z' * prefs.W_y * results.y_z;
baseline_loss = baseline_pi_loss + baseline_y_loss;

% Auxiliary diagnostic: loss of the pointwise median path used in figures.
cf_pi_loss_path = results.pi_cnfctl_med' * prefs.W_pi * results.pi_cnfctl_med;
cf_y_loss_path = results.y_cnfctl_med' * prefs.W_y * results.y_cnfctl_med;
cf_loss_path = cf_pi_loss_path + cf_y_loss_path;

loss_ratio_path = cf_loss_path / baseline_loss;
loss_reduction_path = 1 - loss_ratio_path;
pi_loss_ratio_path = cf_pi_loss_path / baseline_pi_loss;
y_loss_ratio_path = cf_y_loss_path / baseline_y_loss;

n_draws = size(results.pi_cnfctl_draws, 2);
cf_loss_draws = NaN(n_draws, 1);
cf_pi_loss_draws = NaN(n_draws, 1);
cf_y_loss_draws = NaN(n_draws, 1);
% Headline thesis object: evaluate the loss for each coherent posterior
% counterfactual draw before taking posterior summaries.
for i_draw = 1:n_draws
    pi_draw = results.pi_cnfctl_draws(:,i_draw);
    y_draw = results.y_cnfctl_draws(:,i_draw);
    cf_pi_loss_draws(i_draw) = pi_draw' * prefs.W_pi * pi_draw;
    cf_y_loss_draws(i_draw) = y_draw' * prefs.W_y * y_draw;
    cf_loss_draws(i_draw) = cf_pi_loss_draws(i_draw) + cf_y_loss_draws(i_draw);
end

loss_ratio_draws = cf_loss_draws / baseline_loss;
loss_reduction_draws = 1 - loss_ratio_draws;
pi_loss_ratio_draws = cf_pi_loss_draws / baseline_pi_loss;
y_loss_ratio_draws = cf_y_loss_draws / baseline_y_loss;

% Store both the path-based and draw-based summaries explicitly so the
% manuscript never has to infer which object is being discussed.
loss = struct();
% Store every intermediate loss object explicitly so the manuscript can use
% exact numbers without recomputing anything by hand.
loss.preferences = prefs;
loss.baseline_pi_loss = baseline_pi_loss;
loss.baseline_y_loss = baseline_y_loss;
loss.baseline_loss = baseline_loss;
loss.cf_pi_loss_path = cf_pi_loss_path;
loss.cf_y_loss_path = cf_y_loss_path;
loss.cf_loss_path = cf_loss_path;
loss.loss_ratio_path = loss_ratio_path;
loss.loss_reduction_path = loss_reduction_path;
loss.pi_loss_ratio_path = pi_loss_ratio_path;
loss.y_loss_ratio_path = y_loss_ratio_path;
loss.cf_pi_loss_draws = cf_pi_loss_draws;
loss.cf_y_loss_draws = cf_y_loss_draws;
loss.cf_loss_draws = cf_loss_draws;
loss.cf_loss_draw_med = quantile(cf_loss_draws, 0.5);
loss.cf_loss_draw_lb = quantile(cf_loss_draws, 0.16);
loss.cf_loss_draw_ub = quantile(cf_loss_draws, 0.84);
loss.cf_pi_loss_draw_med = quantile(cf_pi_loss_draws, 0.5);
loss.cf_pi_loss_draw_lb = quantile(cf_pi_loss_draws, 0.16);
loss.cf_pi_loss_draw_ub = quantile(cf_pi_loss_draws, 0.84);
loss.cf_y_loss_draw_med = quantile(cf_y_loss_draws, 0.5);
loss.cf_y_loss_draw_lb = quantile(cf_y_loss_draws, 0.16);
loss.cf_y_loss_draw_ub = quantile(cf_y_loss_draws, 0.84);
loss.loss_ratio_draws = loss_ratio_draws;
loss.loss_ratio_draw_med = quantile(loss_ratio_draws, 0.5);
loss.loss_ratio_draw_lb = quantile(loss_ratio_draws, 0.16);
loss.loss_ratio_draw_ub = quantile(loss_ratio_draws, 0.84);
loss.loss_reduction_draws = loss_reduction_draws;
loss.loss_reduction_draw_med = quantile(loss_reduction_draws, 0.5);
loss.loss_reduction_draw_lb = quantile(loss_reduction_draws, 0.16);
loss.loss_reduction_draw_ub = quantile(loss_reduction_draws, 0.84);
loss.pi_loss_ratio_draws = pi_loss_ratio_draws;
loss.pi_loss_ratio_draw_med = quantile(pi_loss_ratio_draws, 0.5);
loss.pi_loss_ratio_draw_lb = quantile(pi_loss_ratio_draws, 0.16);
loss.pi_loss_ratio_draw_ub = quantile(pi_loss_ratio_draws, 0.84);
loss.y_loss_ratio_draws = y_loss_ratio_draws;
loss.y_loss_ratio_draw_med = quantile(y_loss_ratio_draws, 0.5);
loss.y_loss_ratio_draw_lb = quantile(y_loss_ratio_draws, 0.16);
loss.y_loss_ratio_draw_ub = quantile(y_loss_ratio_draws, 0.84);

end
