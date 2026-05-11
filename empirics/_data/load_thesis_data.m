function data = load_thesis_data(datafile, opts)

% Purpose: read the thesis runtime CSV, validate its contract, and rebuild
% the deterministic macro transformations used by the estimators.
% Inputs: CSV path plus optional contract settings.
% Outputs: raw table, transformed series, and audit metadata.

if nargin < 1 || numel(datafile) == 0
    cfg = startup_thesis();
    datafile = cfg.datafile;
end
if nargin < 2 || numel(fieldnames(opts)) == 0
    opts = struct();
end

opts = fill_default_opts(opts);

if ~exist(datafile, 'file')
    error('Requested thesis dataset is missing: %s', datafile);
end

data_table = readtable(datafile, 'Delimiter', ';', 'VariableNamingRule', 'preserve');
present_columns = data_table.Properties.VariableNames;
missing_columns = cell(0, 1);
for i_col = 1:numel(opts.required_columns)
    is_present = false;
    for j_col = 1:numel(present_columns)
        if isequal(opts.required_columns{i_col}, present_columns{j_col})
            is_present = true;
            break
        end
    end
    if ~is_present
        missing_columns{end + 1, 1} = opts.required_columns{i_col}; %#ok<AGROW>
    end
end
if numel(missing_columns) ~= 0
    error([opts.contract_name ' is missing required columns: ' join_cellstr(missing_columns, ', ')]);
end

date = require_numeric_column(data_table, 'date', opts.contract_name);
validate_date_grid(date, opts.contract_name);
validate_sample_endpoints(date, opts.sample_start, opts.sample_end, opts.contract_name);

rgdp = require_numeric_column(data_table, 'rgdp_bea', opts.contract_name);
gdpdef = require_numeric_column(data_table, 'gdpdef_bea', opts.contract_name);

validate_positive_complete_levels(rgdp, 'rgdp_bea', opts.contract_name);
validate_positive_complete_levels(gdpdef, 'gdpdef_bea', opts.contract_name);

rgdp_growth = annualized_log_growth(rgdp);
infl_gdpdef = annualized_log_growth(gdpdef);

data = struct();
data.datafile = datafile;
data.contract_name = opts.contract_name;
data.table = data_table;
data.date = date;
data.rgdp_bea = rgdp;
data.gdpdef_bea = gdpdef;
data.rgdp_growth = rgdp_growth;
data.infl_gdpdef = infl_gdpdef;
data.required_columns = opts.required_columns;
data.sample_start = opts.sample_start;
data.sample_end = opts.sample_end;
data.sample_start_idx = find(date == opts.sample_start, 1);
data.sample_end_idx = find(date == opts.sample_end, 1);
data.sample_idx = (data.sample_start_idx:data.sample_end_idx)';
data.sample_start_label = quarter_label(date(data.sample_start_idx));
data.sample_end_label = quarter_label(date(data.sample_end_idx));
data.file_start_label = quarter_label(date(1));
data.file_end_label = quarter_label(date(end));

end

function opts = fill_default_opts(opts)

if ~isfield(opts, 'required_columns') || numel(opts.required_columns) == 0
    opts.required_columns = {'date', 'ffr', 'lpcom', 'rr_3', 'mp1_tc', ...
        'kanzig_oil_news_qavg', 'rgdp_bea', ...
        'gdpdef_bea', 'ad', 'mar_svariv'};
end
if ~isfield(opts, 'sample_start') || numel(opts.sample_start) == 0
    opts.sample_start = 1975;
end
if ~isfield(opts, 'sample_end') || numel(opts.sample_end) == 0
    opts.sample_end = 2007.75;
end
if ~isfield(opts, 'contract_name') || numel(opts.contract_name) == 0
    opts.contract_name = 'Thesis baseline dataset';
end

end

function series = require_numeric_column(data_table, field_name, contract_name)

series = data_table.(field_name);
if iscell(series) || isstring(series) || ischar(series)
    series = str2double(series);
end
if ~isnumeric(series)
    error('%s column "%s" is not numeric after import.', contract_name, field_name);
end
series = double(series);

end

function validate_date_grid(date, contract_name)

if any(~isfinite(date))
    error('%s contains non-finite date entries.', contract_name);
end
if numel(unique(date)) ~= numel(date)
    error('%s date column contains duplicate quarters.', contract_name);
end
if any(diff(date) <= 0)
    error('%s date column is not strictly increasing.', contract_name);
end
if any(abs(diff(date) - 0.25) > 1e-9)
    error('%s date column is not on the expected quarterly 0.25 grid.', contract_name);
end

end

function validate_sample_endpoints(date, sample_start, sample_end, contract_name)

if numel(find(date == sample_start, 1)) == 0 || numel(find(date == sample_end, 1)) == 0
    error('%s does not contain requested sample endpoints %.2f and %.2f.', ...
        contract_name, sample_start, sample_end);
end

end

function validate_positive_complete_levels(series, field_name, contract_name)

if any(~isfinite(series))
    error('%s level series "%s" contains missing values.', contract_name, field_name);
end
if any(series <= 0)
    error('%s level series "%s" contains nonpositive values.', contract_name, field_name);
end

end

function growth = annualized_log_growth(level_series)

growth = [NaN; 400 * diff(log(level_series))];

end

function label = quarter_label(date_value)

year_value = floor(date_value);
quarter_value = round((date_value - year_value) * 4) + 1;
label = sprintf('%dQ%d', year_value, quarter_value);

end

function joined = join_cellstr(values, delimiter)

joined = values{1};
for i_value = 2:numel(values)
    joined = [joined delimiter values{i_value}]; %#ok<AGROW>
end

end
