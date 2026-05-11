function sample_info = select_estimation_sample(date, requested_start, requested_end, required_series, allow_delayed_start, model_label)

% Purpose: select a valid estimation window for a VAR block.
% Inputs: sample endpoints, the candidate data block, and a flag for
% delayed-start alignment.
% Outputs: index set and effective sample metadata.
% McKay-Wolf implementation link: explicit helper for the sample-alignment
% choices that are implicit in the replication scripts.

if nargin < 5 || isempty(allow_delayed_start)
    allow_delayed_start = false;
end

if nargin < 6 || isempty(model_label)
    model_label = 'VAR';
end

start_idx = find(date == requested_start, 1);
end_idx = find(date == requested_end, 1);
% First make sure the requested calendar window exists in the dataset.
if isempty(start_idx) || isempty(end_idx)
    error('%s sample endpoints %.2f to %.2f are not present in the dataset.', ...
        model_label, requested_start, requested_end);
end

if end_idx < start_idx
    error('%s sample end precedes sample start.', model_label);
end

base_idx = start_idx:end_idx;
if allow_delayed_start
    % Keep the latest starting date that makes every required series
    % observed from the first sample quarter onward.
    first_valid_idx = NaN(1, size(required_series, 2));
    for i_col = 1:size(required_series, 2)
        rel_pos = find(~isnan(required_series(base_idx, i_col)), 1, 'first');
        if isempty(rel_pos)
            error('%s has no observed sample for required series %d.', model_label, i_col);
        end
        first_valid_idx(i_col) = base_idx(rel_pos);
    end
    start_idx = max(first_valid_idx);
end

sample_idx = start_idx:end_idx;
sample_block = required_series(sample_idx, :);
% Any remaining gap after alignment is treated as a data problem, not an
% estimation-stage imputation problem.
if any(isnan(sample_block), 'all')
    error(['%s contains missing values after sample alignment. ', ...
        'Later internal gaps must be fixed in the source data rather than zero-filled.'], model_label);
end

sample_info = struct();
% Return both the requested and the effective sample so downstream code can
% report exactly what window was used.
sample_info.requested_start = requested_start;
sample_info.requested_end = requested_end;
sample_info.start_idx = start_idx;
sample_info.end_idx = end_idx;
sample_info.sample_idx = sample_idx(:);
sample_info.effective_start = date(start_idx);
sample_info.effective_end = date(end_idx);
sample_info.allow_delayed_start = allow_delayed_start;

end
