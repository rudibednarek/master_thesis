function prefs = set_polpref(T, overrides)

% Purpose: construct the simple discounted equal-weight quadratic-loss
% weights used in the thesis evaluation stage.
% Inputs: horizon length T.
% Outputs: one struct containing the preference parameters and the weight
% matrices applied in compute_quadratic_loss.
% Economic interpretation: this object is an evaluation metric for
% comparing historical and counterfactual paths in the thesis. It is not a
% structural welfare function and should not be read as household utility.

if nargin < 2 || isempty(overrides)
    overrides = struct();
end

prefs = struct();
% These are the fixed thesis loss-function weights used for every rule
% comparison in the release.
prefs.lambda_pi = get_pref(overrides, 'lambda_pi', 1);
prefs.lambda_y = get_pref(overrides, 'lambda_y', 1);
prefs.beta = get_pref(overrides, 'beta', 1 / 1.01);
prefs.loss_mode = get_pref(overrides, 'loss_mode', 'current_inflation');

% Build the discounted loss weights for inflation and real growth.
prefs.W = diag(prefs.beta .^ (0:T-1));
prefs.W_y = prefs.lambda_y * prefs.W;

if ~strcmp(char(prefs.loss_mode), 'current_inflation')
    error('Unknown loss_mode "%s".', char(prefs.loss_mode));
end
prefs.W_pi = prefs.lambda_pi * prefs.W;

end

function value = get_pref(overrides, field_name, default_value)

if isfield(overrides, field_name) && ~isempty(overrides.(field_name))
    value = overrides.(field_name);
else
    value = default_value;
end

end
