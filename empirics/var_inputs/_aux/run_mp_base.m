function [IS_1, IS_2] = run_mp_base(cfg)

% Purpose: estimate and save the baseline monetary-policy VAR block.
% Inputs: thesis release config from startup_thesis().
% Outputs: IS_mp_base.mat plus the combined monetary-policy IRF figure.


if nargin < 1 || isempty(cfg)
    cfg = startup_thesis();
end

% Use the default thesis MP specification stored in estimate_mp_var.
[IS_1, IS_2, model_info] = estimate_mp_var(cfg, struct());
% Save the estimated shock objects for the counterfactual layer and then
% export the thesis-facing IRF figure from the same saved file.
save(fullfile(cfg.var_results, 'IS_mp_base.mat'), 'IS_1', 'IS_2', 'model_info');
plot_mp_irfs();

end
