function rule = set_cnfctl_rule(rule_name, T)

% Purpose: define the rule matrices used by the retained thesis
% counterfactuals.
% Inputs: rule name and horizon length.
% Outputs: one rule struct that can be passed directly into get_cnfctl.
% McKay-Wolf implementation link: thesis counterpart to the rule-selection file.
% Economic interpretation: each rule defines the target object whose
% residual is minimized by the feasible McKay-Wolf projection.

rule_name = lower(char(rule_name));

% Start from a blank rule object and then fill the matrices implied by the
% requested policy target.
rule = struct();
rule.rule_name = rule_name;
rule.plot_target = false;

% Each case defines the matrices that map inflation, growth, and the
% instrument path into the rule residual shown in the implementation-error
% figure.
switch rule_name
    case 'ngdp_growth'
        % Because the thesis activity variable is already real GDP growth,
        % NGDP growth targeting is implemented as period-by-period
        % inflation plus growth. The code therefore maps the thesis
        % nominal-income target directly into pi_t + y_t.
        rule.A_pi = eye(T);
        rule.A_y = eye(T);
        rule.A_ib = zeros(T,T);
        rule.rule_label = 'NGDP Growth Targeting';
        rule.target_label = 'Rule-Implied NGDP-Growth Reference Line';
        rule.rule_object_label = '$\pi + y$';
        rule.plot_target = true;
    case 'ngdp_level'
        % Level targeting cumulates the same nominal-growth object over
        % time, which makes the rule history dependent. Economically, the
        % rule asks policy to close the cumulative post-shock nominal GDP
        % gap rather than only the current-quarter nominal growth gap.
        C = tril(ones(T));
        rule.A_pi = C;
        rule.A_y = C;
        rule.A_ib = zeros(T,T);
        rule.rule_label = 'NGDP Level Targeting';
        rule.target_label = 'Rule-Implied NGDP-Level Reference Line';
        rule.rule_object_label = '$\sum (\pi + y)$';
    case 'strict_it'
        rule.A_pi = eye(T);
        rule.A_y = zeros(T,T);
        rule.A_ib = zeros(T,T);
        rule.rule_label = 'Strict Inflation Targeting';
        rule.target_label = 'Rule-Implied Inflation Reference Line';
        rule.rule_object_label = '$\pi$';
        rule.plot_target = true;
    case 'real_growth_stabilization'
        % Thesis analogue to the McKay-Wolf output-stabilization
        % diagnostic. Because the thesis real-side object is real GDP
        % growth rather than an output gap, the rule stabilizes the growth
        % deviation itself.
        rule.A_pi = zeros(T,T);
        rule.A_y = eye(T);
        rule.A_ib = zeros(T,T);
        rule.rule_label = 'Real-Growth Stabilization';
        rule.target_label = 'Rule-Implied Real-Growth Reference Line';
        rule.rule_object_label = '$y$';
        rule.target_panel = 'y';
    case 'interest_rate_peg'
        % McKay-Wolf-style instrument diagnostic: keep the policy-rate
        % deviation close to zero after the oil-news shock.
        rule.A_pi = zeros(T,T);
        rule.A_y = zeros(T,T);
        rule.A_ib = eye(T);
        rule.rule_label = 'Interest-Rate Peg';
        rule.target_label = 'Rule-Implied Interest-Rate Reference Line';
        rule.rule_object_label = '$i$';
        rule.target_panel = 'ib';
    otherwise
        error('Unknown rule_name "%s".', rule_name);
end

end
