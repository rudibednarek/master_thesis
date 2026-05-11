function [IS, model_info] = estimate_cholesky_var(vardata, n_lags, constant, IRF_hor, n_draws, shock_pos)

% Adapted from the McKay-Wolf VAR/IRF replication workflow.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: estimate one reduced-form VAR and convert it into recursive IRFs.
% Inputs: stacked VAR data, lag/trend settings, horizon, draw count, and
% the positions of the identified shocks.
% Outputs: IRFs plus the diagnostics reused by supplementary checks.
% McKay-Wolf implementation link: thesis helper that packages the same
% reduced-form and Cholesky steps the replication scripts perform inline.

if nargin < 6
    error('estimate_cholesky_var requires vardata, n_lags, constant, IRF_hor, n_draws, and shock_pos.');
end

% Infer the size of the system and normalize the shock positions into a
% row vector for the loops below.
n_y = size(vardata, 2);
shock_pos = shock_pos(:)';
n_shocks = numel(shock_pos);

% Build the lagged regression problem and then draw from the diffuse
% reduced-form posterior used in the McKay-Wolf implementation.
[X, Y] = build_var_regressors(vardata, n_lags, constant);
[B_draws, Sigma_draws, B_OLS, Sigma_OLS] = bvar_fn(vardata, n_lags, constant, n_draws);

% Preallocate all IRF containers before constructing the recursive IRFs.
IS = struct();
IS.shock_pos = shock_pos;
IS.IRF = NaN(IRF_hor, n_y, n_shocks, n_draws);
IS.IRF_med = NaN(IRF_hor, n_y, n_shocks);
IS.IRF_lb = NaN(IRF_hor, n_y, n_shocks);
IS.IRF_ub = NaN(IRF_hor, n_y, n_shocks);
IS.IRF_OLS = NaN(IRF_hor, n_y, n_shocks);

IRF_OLS_full = build_irf_block(B_OLS, Sigma_OLS, n_y, n_lags, IRF_hor);

% Extract only the requested identified shocks from the full system-wide
% IRF object.
for i_shock = 1:n_shocks
    IS.IRF_OLS(:, :, i_shock) = squeeze(IRF_OLS_full(:, shock_pos(i_shock), :))';
end

for i_draw = 1:n_draws
    IRF_draw_full = build_irf_block(B_draws(:, :, i_draw), Sigma_draws(:, :, i_draw), n_y, n_lags, IRF_hor);
    for i_shock = 1:n_shocks
        IS.IRF(:, :, i_shock, i_draw) = squeeze(IRF_draw_full(:, shock_pos(i_shock), :))';
    end
end

% Summarize the posterior draw distribution horizon by horizon.
for i_hor = 1:IRF_hor
    for i_var = 1:n_y
        for i_shock = 1:n_shocks
            draw_slice = squeeze(IS.IRF(i_hor, i_var, i_shock, :));
            IS.IRF_med(i_hor, i_var, i_shock) = quantile(draw_slice, 0.5);
            IS.IRF_lb(i_hor, i_var, i_shock) = quantile(draw_slice, 0.16);
            IS.IRF_ub(i_hor, i_var, i_shock) = quantile(draw_slice, 0.84);
        end
    end
end

residuals = Y - X * B_OLS;

% Keep enough reduced-form information to diagnose the estimation later.
model_info = struct();
model_info.X = X;
model_info.Y = Y;
model_info.residuals = residuals;
model_info.B_OLS = B_OLS;
model_info.Sigma_OLS = Sigma_OLS;
model_info.n_lags = n_lags;
model_info.constant = constant;
model_info.IRF_hor = IRF_hor;
model_info.n_draws = n_draws;
model_info.n_y = n_y;
model_info.T = size(Y, 1);
model_info.vardata = vardata;
model_info.companion_root_modulus = compute_companion_root_modulus(B_OLS, n_y, n_lags);
model_info.portmanteau = compute_multivariate_portmanteau(residuals, n_lags, [8 12]);

end

function [X, Y] = build_var_regressors(data, n_lags, constant)

% Build the lagged-regressor matrix for the reduced-form VAR.

n_var = size(data, 2);
m = n_var * n_lags + constant;

Y = data(n_lags + 1:end, :);
T = size(Y, 1);
X = zeros(T, m);
% Fill the lag blocks one lag at a time in standard VAR order.
for i_lag = 1:n_lags
    X(:, n_var * (i_lag - 1) + 1:n_var * i_lag) = data((n_lags - (i_lag - 1)):end - i_lag, :);
end

if constant == 1
    X(:, n_var * n_lags + 1) = ones(T, 1);
elseif constant == 2
    X(:, n_var * n_lags + 1) = ones(T, 1);
    X(:, n_var * n_lags + 2) = (1:T)';
elseif constant == 3
    X(:, n_var * n_lags + 1) = ones(T, 1);
    X(:, n_var * n_lags + 2) = (1:T)';
    X(:, n_var * n_lags + 3) = ((1:T)'.^2);
else
    error('Unsupported deterministic specification code: %d', constant);
end

end

function IRF_full = build_irf_block(B, Sigma_u, n_y, n_lags, IRF_hor)

% Convert one reduced-form draw into recursive IRFs using a Cholesky
% factorization of the covariance matrix.

IRF_full = NaN(n_y, n_y, IRF_hor);

bench_rot = chol(Sigma_u, 'lower');

IRF_Wold = zeros(n_y, n_y, IRF_hor);
IRF_Wold(:, :, 1) = eye(n_y);

% Build the Wold moving-average coefficients recursively from the reduced-
% form lag matrices.
for l = 1:IRF_hor
    if l < IRF_hor
        for j = 1:min(l, n_lags)
            lag_block = B(1 + (j - 1) * n_y:j * n_y, :)';
            IRF_Wold(:, :, l + 1) = IRF_Wold(:, :, l + 1) + lag_block * IRF_Wold(:, :, l - j + 1);
        end
    end
end

% Rotate the Wold coefficients with the recursive Cholesky factor to get
% identified structural IRFs.
for i_hor = 1:IRF_hor
    IRF_full(:, :, i_hor) = IRF_Wold(:, :, i_hor) * bench_rot;
end

end

function value = compute_companion_root_modulus(B_OLS, n_y, n_lags)

% Summarize dynamic stability through the largest companion-root modulus.

companion = zeros(n_y * n_lags);
companion(1:n_y, 1:n_y * n_lags) = B_OLS(1:n_y * n_lags, :)';
if n_lags > 1
    companion(n_y + 1:end, 1:end - n_y) = eye(n_y * (n_lags - 1));
end
value = max(abs(eig(companion)));

end

function stats = compute_multivariate_portmanteau(residuals, model_lag_order, test_lags)

% Compute small-sample-adjusted multivariate Portmanteau diagnostics for
% residual serial correlation at selected horizons.

T = size(residuals, 1);
n_y = size(residuals, 2);
Gamma0 = (residuals' * residuals) / T;
Gamma0 = (Gamma0 + Gamma0') * 0.5;
Gamma0_inv = inv(Gamma0);

stats = repmat(struct('lag', NaN, 'statistic', NaN, 'df', NaN, 'p_value', NaN), numel(test_lags), 1);
for i_test = 1:numel(test_lags)
    h = test_lags(i_test);
    q_stat = 0;
    for k = 1:h
        Gamma_k = (residuals((k + 1):end, :)' * residuals(1:end - k, :)) / T;
        q_stat = q_stat + trace(Gamma_k' * Gamma0_inv * Gamma_k * Gamma0_inv) / (T - k);
    end
    q_stat = (T ^ 2) * q_stat;
    df = n_y ^ 2 * max(h - model_lag_order, 0);
    if df > 0
        p_value = 1 - gammainc(q_stat / 2, df / 2, 'lower');
    else
        p_value = NaN;
    end
    stats(i_test).lag = h;
    stats(i_test).statistic = q_stat;
    stats(i_test).df = df;
    stats(i_test).p_value = p_value;
end

end
