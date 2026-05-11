function [y_z_cnfctl,pi_z_cnfctl,ib_z_cnfctl,nu_z,policy_error] = cnfctl_fn(A_y,A_pi,A_ib,...
    Theta_pi,Theta_y,Theta_ib,pi_z,y_z,ib_z)

% Adapted from the McKay-Wolf policy-counterfactual replication code.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: solve the McKay-Wolf counterfactual projection problem for one
% baseline path and one set of policy-shock transmission matrices.
% Inputs: rule matrices, policy-shock transmission blocks, and the
% baseline oil-shock paths for inflation, growth, and the interest rate.
% Outputs: feasible counterfactual paths, policy-shock weights, and the
% remaining rule residual.
% Economic interpretation: this is not an unconstrained optimal-policy
% problem. It chooses the linear combination of observed monetary-policy
% shock responses that best enforces the requested rule within the finite
% empirical policy span.

% Solve the least-squares problem directly instead of explicitly inverting
% the normal equations. This keeps the McKay-Wolf objective unchanged while
% making the computation numerically safer when the policy span is close to
% collinear.
Gamma = A_pi * Theta_pi + A_y * Theta_y + A_ib * Theta_ib;
target_term = A_pi * pi_z + A_y * y_z + A_ib * ib_z;
% Solve for the shock weights that minimize the remaining rule residual.
nu_z = -Gamma \ target_term;

% Apply the fitted policy-shock combination to the baseline paths.
y_z_cnfctl  = y_z + Theta_y * nu_z;
pi_z_cnfctl = pi_z + Theta_pi * nu_z;
ib_z_cnfctl = ib_z + Theta_ib * nu_z;

% The implementation error is the remaining rule residual after the
% feasible counterfactual has been constructed.
policy_error = A_y * y_z_cnfctl + A_pi * pi_z_cnfctl + A_ib * ib_z_cnfctl;
