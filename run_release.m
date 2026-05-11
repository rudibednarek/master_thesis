function outputs = run_release(stage)

% Public replication entrypoint.
%
% Usage from the repository root:
%   addpath(pwd)
%   run_release('main')
%   run_release('robustness')
%   run_release('extension')
%   run_release('all')

if nargin < 1 || isempty(stage)
    stage = "all";
end
stage = lower(string(stage));
valid_stages = ["main", "robustness", "extension", "all"];
if ~any(stage == valid_stages)
    error('Unknown release stage "%s". Use main, robustness, extension, or all.', stage);
end

orig_dir = pwd;
cleanup = onCleanup(@() cd(orig_dir)); %#ok<NASGU>

release_root = fileparts(mfilename('fullpath'));
manifest_file = fullfile(release_root, 'THESIS_OUTPUT_MANIFEST.csv');
manifest = readtable(manifest_file, 'TextType', 'string');

if ~ismember('public_stage', manifest.Properties.VariableNames)
    error('THESIS_OUTPUT_MANIFEST.csv must include a public_stage column.');
end

cfg = startup_thesis();
check_release_dependencies();

outputs = struct();
if stage == "main" || stage == "all"
    fprintf('\n[main] Rebuilding baseline data, VAR, rule, and appendix-support outputs...\n');
    outputs.main = run_main_results();
end

if stage == "robustness" || stage == "all"
    fprintf('\n[robustness] Rebuilding robustness outputs...\n');
    outputs.robustness = run_robustness_suite();
end

if stage == "extension" || stage == "all"
    fprintf('\n[extension] Rebuilding post-ZLB Swanson extension outputs...\n');
    addpath(fullfile(release_root, 'extensions', 'post_zlb_2019'));
    outputs.extension = run_post_zlb_extension();
end

verify_manifest_objects(manifest, release_root, stage);
verify_no_extra_result_files(manifest, release_root, stage);
write_reproduction_manifest(manifest, release_root, cfg, stage);

fprintf('\nRelease stage "%s" completed and manifest checks passed.\n', stage);

end

function check_release_dependencies()

required_functions = {'readtable', 'tiledlayout', ...
    'exportgraphics', 'quantile', 'iwishrnd'};
missing = {};
for i_fn = 1:numel(required_functions)
    fn = required_functions{i_fn};
    if exist(fn, 'file') == 0 && exist(fn, 'builtin') == 0
        missing{end + 1} = fn; %#ok<AGROW>
    end
end

if ~isempty(missing)
    error(['MATLAB dependency check failed. Missing function(s): %s. ', ...
        'The release requires base MATLAB plus the Statistics and Machine Learning Toolbox.'], ...
        strjoin(missing, ', '));
end

end

function verify_manifest_objects(manifest, release_root, stage)

stage_manifest = manifest_for_stage(manifest, stage);
missing = strings(0, 1);
empty_files = strings(0, 1);
for i_row = 1:height(stage_manifest)
    rel_path = stage_manifest.path(i_row);
    full_path = manifest_full_path(release_root, rel_path);
    if ~exist(full_path, 'file')
        missing(end + 1, 1) = rel_path; %#ok<AGROW>
        continue
    end
    info = dir(full_path);
    if isempty(info) || info.bytes == 0
        empty_files(end + 1, 1) = rel_path; %#ok<AGROW>
    end
end

if ~isempty(missing)
    error('Manifest verification failed for stage "%s". Missing object(s):\n%s', ...
        stage, strjoin(missing, newline));
end
if ~isempty(empty_files)
    error('Manifest verification failed for stage "%s". Empty object(s):\n%s', ...
        stage, strjoin(empty_files, newline));
end

end

function verify_no_extra_result_files(manifest, release_root, stage)

allowed = strings(height(manifest), 1);
for i_row = 1:height(manifest)
    allowed(i_row) = lower(string(normalize_path(manifest_full_path(release_root, manifest.path(i_row)))));
end

stage_manifest = manifest_for_stage(manifest, stage);
result_dirs = unique(fileparts_from_manifest(stage_manifest, release_root));
extras = strings(0, 1);
for i_dir = 1:numel(result_dirs)
    files = dir(fullfile(result_dirs(i_dir), '**', '*'));
    for i_file = 1:numel(files)
        if files(i_file).isdir
            continue
        end
        full_name = lower(string(normalize_path(fullfile(files(i_file).folder, files(i_file).name))));
        if ~any(allowed == full_name)
            extras(end + 1, 1) = string(relative_to_release(release_root, full_name)); %#ok<AGROW>
        end
    end
end

if ~isempty(extras)
    error('Production result folders contain non-manifest file(s):\n%s', ...
        strjoin(unique(extras), newline));
end

end

function stage_manifest = manifest_for_stage(manifest, stage)

if stage == "all"
    stage_manifest = manifest;
else
    stage_manifest = manifest(manifest.public_stage == stage, :);
end

end

function result_dirs = fileparts_from_manifest(manifest, release_root)

mask = contains(manifest.path, '/_results/');
paths = strings(sum(mask), 1);
idx = find(mask);
for i = 1:numel(idx)
    rel_path = char(manifest.path(idx(i)));
    marker_idx = strfind(rel_path, '/_results/');
    result_root_rel = rel_path(1:(marker_idx(1) + length('/_results') - 1));
    paths(i) = string(manifest_full_path(release_root, result_root_rel));
end
result_dirs = unique(paths);

end

function write_reproduction_manifest(manifest, release_root, cfg, stage)

stage_manifest = manifest_for_stage(manifest, stage);
out_file = fullfile(release_root, 'reproduction_manifest.txt');
fid = fopen(out_file, 'w');
cleanup = onCleanup(@() fclose(fid)); %#ok<NASGU>

fprintf(fid, 'Thesis release reproduction manifest\n');
fprintf(fid, 'Stage: %s\n', stage);
fprintf(fid, 'Generated: %s\n', datestr(now, 31));
fprintf(fid, 'MATLAB: %s\n', version);
fprintf(fid, 'RNG seed: %d\n', cfg.rng_seed);
fprintf(fid, 'Manifest rows checked: %d\n\n', height(stage_manifest));

for i_row = 1:height(stage_manifest)
    rel_path = stage_manifest.path(i_row);
    full_path = manifest_full_path(release_root, rel_path);
    info = dir(full_path);
    fprintf(fid, '%s | %s | %s | %s | %d bytes | %s\n', ...
        char(rel_path), char(stage_manifest.public_stage(i_row)), ...
        char(stage_manifest.type(i_row)), char(stage_manifest.visible_or_intermediate(i_row)), ...
        info.bytes, datestr(info.datenum, 31));
end

end

function full_path = manifest_full_path(release_root, rel_path)

full_path = fullfile(release_root, strrep(char(rel_path), '/', filesep));

end

function path_out = normalize_path(path_in)

path_out = char(java.io.File(char(path_in)).getCanonicalPath());

end

function rel = relative_to_release(release_root, full_path)

root_norm = lower(string(normalize_path(release_root)));
full_norm = lower(string(normalize_path(full_path)));
prefix = root_norm + string(filesep);
if startsWith(full_norm, prefix)
    rel = extractAfter(full_norm, strlength(prefix));
    rel = replace(rel, string(filesep), "/");
else
    rel = full_norm;
end

end
