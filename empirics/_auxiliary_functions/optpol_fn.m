function [y_z_optpol, pi_z_optpol, ib_z_optpol, nu_z_optpol] = optpol_fn(W_pi, W_y, ...
    Theta_pi, Theta_y, Theta_ib, pi_z, y_z, ib_z)

% Adapted from the McKay-Wolf policy-counterfactual replication code.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: solve the finite-span optimal-policy counterfactual.
% Inputs: loss weights, policy-shock transmission matrices, and the fixed
% baseline oil-shock paths.
% Outputs: loss-minimizing feasible paths and the implied policy-shock
% weights.
% McKay-Wolf implementation link: thesis counterpart to their empirical optpol_fn.
% Economic interpretation: this is the best stabilization path attainable
% within the retained empirical policy-shock span for the maintained loss
% function. It is not an estimated policy rule or institutional regime.

lhs = Theta_pi' * W_pi * Theta_pi + Theta_y' * W_y * Theta_y;
rhs = Theta_pi' * W_pi * pi_z + Theta_y' * W_y * y_z;

% Solve the normal equations using MATLAB's linear solver rather than an
% explicit inverse. This preserves the McKay-Wolf objective while improving
% numerical behavior if the finite policy span is nearly collinear.
nu_z_optpol = -(lhs \ rhs);

y_z_optpol = y_z + Theta_y * nu_z_optpol;
pi_z_optpol = pi_z + Theta_pi * nu_z_optpol;
ib_z_optpol = ib_z + Theta_ib * nu_z_optpol;

end
