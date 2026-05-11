function run_vars()

% Purpose: estimate the two baseline VAR blocks used everywhere else in the
% thesis release.
% Inputs: frozen consolidated thesis dataset stored in empirics/_data/_data.csv.
% Outputs: IS_mp_base.mat, IS_oil_var.mat, figure_mp_joint, figure_oil_var.
% Pipeline role: this is the thesis equivalent of the McKay-Wolf run_vars
% entrypoint in McKay-Wolf.

orig_dir = pwd;
cleanup = onCleanup(@() cd(orig_dir)); %#ok<NASGU>

cfg = startup_thesis();

disp('I am running the baseline monetary policy VAR.');
% The baseline policy span is one input into every later counterfactual.
run_mp_base(cfg);
disp('Done!');

disp('I am running the non-policy VAR.');
% The oil VAR supplies the historical baseline path that the feasible
% counterfactual tries to offset.
run_oil_var(cfg);
disp('Done!');

end
