function value = thesis_impl_err_max30(result)

% Maximum absolute rule residual over the first thirty quarters, the
% horizon range emphasized in the thesis figures.

h30 = min(30, numel(result.rule_error_med));
value = max(abs(result.rule_error_med(1:h30)));

end
