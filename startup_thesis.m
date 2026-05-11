function cfg = startup_thesis()

% Purpose: initialize the frozen thesis-release environment.
% Inputs: none; all baseline settings are defined here explicitly.
% Outputs: config struct plus required output folders.
% Pipeline role: every release entrypoint starts here before touching data,
% VAR estimation, counterfactual construction, or data documentation.

root = fileparts(mfilename('fullpath'));
empirics_root = fullfile(root, 'empirics');

% Store all baseline paths and fixed thesis design choices in one struct so
% every later script reads the same settings.
cfg = struct();
cfg.root = root;
cfg.empirics_root = empirics_root;
cfg.datafile = fullfile(empirics_root, '_data', '_data.csv');
cfg.data_results = fullfile(empirics_root, '_data', '_results');
cfg.var_results = fullfile(empirics_root, 'var_inputs', '_results');
cfg.pc_results = fullfile(empirics_root, 'policy_counterfactuals', '_results');
cfg.sample_start = 1975;
cfg.sample_end = 2007.75;
cfg.nonpolicy_shock_name = 'kanzig_oil_news_qavg';
cfg.rng_seed = 0;

restoredefaultpath;
% Keep the MATLAB path intentionally narrow so the thesis release is
% self-contained and does not depend on ambient replication paths.
addpath(cfg.root)
addpath(fullfile(empirics_root, '_auxiliary_functions'))
addpath(fullfile(empirics_root, '_data'))
addpath(fullfile(empirics_root, 'var_inputs'))
addpath(fullfile(empirics_root, 'var_inputs', '_aux'))
addpath(fullfile(empirics_root, 'policy_counterfactuals'))
addpath(fullfile(empirics_root, 'policy_counterfactuals', '_aux'))

required_dirs = {fileparts(cfg.datafile), cfg.data_results, cfg.var_results, cfg.pc_results};
% Create the output folders on demand so first-time runs do not fail on
% missing directories.
for i_dir = 1:numel(required_dirs)
    if ~exist(required_dirs{i_dir}, 'dir')
        mkdir(required_dirs{i_dir});
    end
end

rng(cfg.rng_seed, 'twister');

required_files = {cfg.datafile};

% Fail early if the frozen runtime dataset is not present.
for i_file = 1:numel(required_files)
    if ~exist(required_files{i_file}, 'file')
        error(['Required release input file is missing: %s. ', ...
            'The thesis release now starts from the frozen runtime dataset _data.csv.'], ...
            required_files{i_file});
    end
end

fprintf('Thesis release ready. MATLAB %s | RNG seed %d\n', version, cfg.rng_seed);
fprintf('Release root: %s\n', cfg.root);

end
