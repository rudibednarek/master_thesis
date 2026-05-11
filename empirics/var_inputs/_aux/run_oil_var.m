function IS_oil_var = run_oil_var(cfg)

% Purpose: estimate and save the baseline oil-news VAR block.
% Inputs: thesis release config from startup_thesis().
% Outputs: IS_oil_var.mat plus the baseline oil-shock IRF figure.
% McKay-Wolf implementation link: this is the thesis counterpart to the
% var_inputs/_aux/run_inv stage, with the oil-news shock as the non-policy
% disturbance.

if nargin < 1 || isempty(cfg)
    cfg = startup_thesis();
end

% Use the fixed thesis oil-VAR specification with no imputation.
[IS_oil_var, model_info] = estimate_oil_var(cfg, struct());
% Save the baseline non-policy shock object and then export the thesis
% figure built from it.
save(fullfile(cfg.var_results, 'IS_oil_var.mat'), 'IS_oil_var', 'model_info');
plot_oil_irfs();

end
