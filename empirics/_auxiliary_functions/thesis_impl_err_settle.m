function value = thesis_impl_err_settle(result, threshold)

% First horizon from which the absolute rule residual remains below the
% selected threshold. NaN means the rule miss never settles inside the
% computed projection horizon.

if nargin < 2 || isempty(threshold)
    threshold = 0.1;
end

abs_err = abs(result.rule_error_med(:));
value = NaN;
for i_hor = 1:numel(abs_err)
    if all(abs_err(i_hor:end) < threshold)
        value = i_hor;
        return
    end
end

end
