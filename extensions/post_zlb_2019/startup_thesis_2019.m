function cfg = startup_thesis_2019()

% Purpose: initialize the separate post-ZLB Swanson extension environment.
% Inputs: none; all extension settings are fixed here explicitly.
% Outputs: config struct plus dedicated extension result folders.
% Pipeline role: every 2019 shadow-rate entrypoint starts here.

root = fileparts(mfilename('fullpath'));
extension_empirics_root = fullfile(root, 'empirics');
shared_release_root = fileparts(fileparts(root));
shared_empirics_root = fullfile(shared_release_root, 'empirics');

% Keep the extension settings separate from the baseline so both pipelines
% can coexist without overwriting each other's outputs.
cfg = struct();
cfg.root = root;
cfg.empirics_root = shared_empirics_root;
cfg.extension_empirics_root = extension_empirics_root;
cfg.shared_release_root = shared_release_root;
cfg.shared_empirics_root = shared_empirics_root;
cfg.variant_tag = 'post_zlb_2019q2_swanson';
cfg.variant_label = 'Post-ZLB 2019Q2 Swanson Extension';
cfg.datafile = fullfile(extension_empirics_root, '_data', 'data_post_ZLB_extension.csv');
cfg.var_results = fullfile(extension_empirics_root, 'var_inputs', '_results', cfg.variant_tag);
cfg.pc_results = fullfile(extension_empirics_root, 'policy_counterfactuals', '_results', cfg.variant_tag);
cfg.sample_start = 1994;
cfg.sample_end = 2019.25;
cfg.nonpolicy_shock_name = 'kanzig_oil_news_qavg';
cfg.instrument_field = 'shadow_wx';
cfg.instrument_label = 'Shadow Rate';
cfg.mp_shock_fields = {'sw_fg', 'sw_target'};
cfg.mp_shock_labels = {'Forward Guidance Shock', 'Target Rate Shock'};
cfg.mp_vardata_order = {'sw_fg', 'rgdp_growth', 'infl_gdpdef', ...
    'lpcom', 'sw_target', 'shadow_wx'};
cfg.mp_shock_positions = [1 5];
cfg.mp_outcome_positions = [2 3 6];
cfg.mp_ordering_label = '[forward guidance, output, inflation, commodity prices, target, shadow rate]';
cfg.lpcom_field = 'lpcom';
cfg.lpcom_source = 'bridged_wpsid62';
cfg.n_lags = 4;
cfg.constant = 2;
cfg.IRF_hor = 100;
cfg.n_draws = 10000;
cfg.rng_seed = 0;

restoredefaultpath;
% Keep the extension self-contained while reusing only the shared baseline
% estimation and counterfactual code that it actually depends on.
addpath(cfg.root)
addpath(fullfile(extension_empirics_root, '_data'))
addpath(fullfile(extension_empirics_root, 'var_inputs', '_aux'))
addpath(shared_release_root)
addpath(fullfile(shared_empirics_root, '_auxiliary_functions'))
addpath(fullfile(shared_empirics_root, '_data'))
addpath(fullfile(shared_empirics_root, 'var_inputs'))
addpath(fullfile(shared_empirics_root, 'var_inputs', '_aux'))
addpath(fullfile(shared_empirics_root, 'policy_counterfactuals'))
addpath(fullfile(shared_empirics_root, 'policy_counterfactuals', '_aux'))

required_dirs = {fileparts(cfg.datafile), cfg.var_results, cfg.pc_results};
% Create the extension result folders automatically before estimation.
for i_dir = 1:numel(required_dirs)
    if ~exist(required_dirs{i_dir}, 'dir')
        mkdir(required_dirs{i_dir});
    end
end

rng(cfg.rng_seed, 'twister');

% The post-ZLB extension should stop immediately if its dedicated input
% file is not available.
if ~exist(cfg.datafile, 'file')
    error('Required extension input file is missing: %s', cfg.datafile);
end

fprintf('Post-ZLB Swanson extension ready. MATLAB %s | RNG seed %d\n', version, cfg.rng_seed);
fprintf('Extension root: %s\n', cfg.root);

end
