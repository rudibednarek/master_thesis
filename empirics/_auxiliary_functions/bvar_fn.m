function [B_draws,Sigma_draws,B_OLS,Sigma_OLS] = bvar_fn(data,n_lags,constant,n_draws)

% Adapted from the McKay-Wolf policy-counterfactual replication code.
% Original code copyright (c) 2023 Christian Wolf, MIT License.
% See THIRD_PARTY_NOTICES.md for the retained third-party notice.
% Purpose: draw reduced-form VAR coefficients and covariances from the flat
% posterior used in the McKay-Wolf implementation.
% Inputs: VAR data block, lag count, deterministic-term code, draw count.
% Outputs: posterior draws plus the OLS/posterior-mean estimates.
% McKay-Wolf implementation link: retained helper with light documentation only.

%----------------------------------------------------------------
% Preparations
%----------------------------------------------------------------

n_var = size(data,2);                % number of endogenous variables
m     = n_var*n_lags + constant;     % number of exogenous variables

% Split the VAR data into the left-hand-side variables and the lagged
% regressor matrix used in the reduced-form system.
yt = data(n_lags+1:end,:);
T  = size(yt,1);
xt = zeros(T,n_var*n_lags+constant);
for i=1:n_lags
    xt(:,n_var*(i-1)+1:n_var*i) = data((n_lags-(i-1)):end-i,:) ;
end
if constant==1
    xt(:,n_var*n_lags+1)=ones(T,1);
elseif constant == 2
    xt(:,n_var*n_lags+1)=ones(T,1);
    xt(:,n_var*n_lags+2)=[1:1:T]';
elseif constant == 3
    xt(:,n_var*n_lags+1)=ones(T,1);
    xt(:,n_var*n_lags+2)=[1:1:T]';
    xt(:,n_var*n_lags+3)=([1:1:T].^2)';
else
    error('Unsupported deterministic specification code: %d', constant);
end

% Multivariate-regression notation used in the McKay-Wolf derivation.
Y = yt; % T by n_var matrix of observations
X = xt; % T by (nvar*nlag+1) matrix of regressors

% Diffuse prior for reduced-form parameters.

nnuBar              = 0;
OomegaBarInverse    = zeros(m);
PpsiBar             = zeros(m,n_var);
PphiBar             = zeros(n_var);

% Closed-form posterior moments under the diffuse prior.
nnuTilde            = T +nnuBar;
OomegaTilde         = (X'*X  + OomegaBarInverse)\eye(m);
OomegaTildeInverse  =  X'*X  + OomegaBarInverse;
PpsiTilde           = OomegaTilde*(X'*Y + OomegaBarInverse*PpsiBar);
PphiTilde           = Y'*Y + PphiBar + PpsiBar'*OomegaBarInverse*PpsiBar - PpsiTilde'*OomegaTildeInverse*PpsiTilde;
PphiTilde           = (PphiTilde'+PphiTilde)*0.5;

%----------------------------------------------------------------
% Draw from Posterior
%----------------------------------------------------------------

% definitios used to store orthogonal-reduced-form draws, volume elements, and unnormalized weights
B_draws         = NaN(m,n_var,n_draws); % reduced-form lag parameters
Sigma_draws     = NaN(n_var,n_var,n_draws); % reduced-form covariance matrices

% This matrix is reused inside every conditional B|Sigma draw.
cholOomegaTilde = chol(OomegaTilde)'; % this matrix is used to draw B|Sigma below

% draws from posterior
for i_draw = 1:n_draws
    
    % Draw Sigma first and then draw B conditional on Sigma from the
    % conjugate posterior.
    Sigmadraw     = iwishrnd(PphiTilde,nnuTilde);
    cholSigmadraw = chol(Sigmadraw)';
    Bdraw         = kron(cholSigmadraw,cholOomegaTilde)*randn(m*n_var,1) + reshape(PpsiTilde,n_var*m,1);
    Bdraw         = reshape(Bdraw,n_var*n_lags+constant,n_var);
    
    % store reduced-form draws
    B_draws(:,:,i_draw)     = Bdraw;
    Sigma_draws(:,:,i_draw) = Sigmadraw;
    
end

%----------------------------------------------------------------
% Collect Results
%----------------------------------------------------------------

% The posterior mean under the diffuse prior coincides with the OLS point
% estimate used for the baseline path and diagnostics.
B_OLS = PpsiTilde;
Sigma_OLS = PphiTilde/T;
