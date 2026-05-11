# Thesis Replication Release

This repository contains the clean MATLAB replication package for the
empirical figures and tables shown in the thesis. It follows the McKay-Wolf
empirical organization: frozen data, VAR inputs, feasible policy
counterfactuals, and one retained post-ZLB sample extension.

## File Structure

- `run_release.m`: main public entry point for the replication package.
- `run_all_release.m`: backward-compatible wrapper for `run_release('all')`.
- `empirics/_data`: frozen baseline data and data-section outputs.
- `empirics/var_inputs`: baseline oil and monetary-policy VAR inputs.
- `empirics/policy_counterfactuals`: feasible rule counterfactuals,
  loss tables, robustness tables, and related helpers.
- `empirics/illustrate_method`: optional stylized methodology illustration;
  this is not part of the empirical output manifest.
- `extensions/post_zlb_2019`: retained 1994Q1-2019Q2 Swanson/Wu-Xia
  appendix extension.
- `DATA_CONSTRUCTION.md`: runtime column names, source lineage, support
  ranges, and quarterly treatment for the frozen datasets.
- `THESIS_OUTPUT_MANIFEST.csv`: authoritative list of required empirical
  output files.
- `THIRD_PARTY_NOTICES.md`: retained notices for adapted McKay-Wolf code
  and third-party helper routines.

## Requirements

- MATLAB with base table/graphics functionality.
- Statistics and Machine Learning Toolbox (`quantile`, `iwishrnd`).
- No internet access is required. The runtime data are included in:
  - `empirics/_data/_data.csv`
  - `extensions/post_zlb_2019/empirics/_data/data_post_ZLB_extension.csv`

## Public Commands

Run from the repository root in MATLAB:

```matlab
addpath(pwd)
run_release('main')
run_release('robustness')
run_release('extension')
run_release('all')
```

- `main` rebuilds the baseline data tables, baseline oil and monetary-policy
  VAR figures/MAT files, headline counterfactual figures, the main rule
  comparison table, supporting-rule figures, and the appendix supporting-rule
  loss table.
- `robustness` rebuilds the lag-selection audit, policy-span robustness,
  post-1988 common-sample robustness, lag and deterministic-term robustness
  tables, and supplementary diagnostics table.
- `extension` rebuilds the retained post-ZLB extension using Swanson
  forward-guidance and target-rate shocks with the Wu-Xia shadow rate. LSAP
  shock files are not part of the retained code/data release.
- `all` runs all stages, verifies the full manifest, and writes
  `reproduction_manifest.txt`.

The optional stylized methodology illustration is outside the empirical
manifest. It can be regenerated separately:

```matlab
cd(fullfile(pwd, 'empirics', 'illustrate_method'))
make_method_projection_illustration
```

## Thesis Output Map

`THESIS_OUTPUT_MANIFEST.csv` is the authoritative list of required outputs.
Each row records the generating stage, public command, visibility, and
whether the thesis compile requires the file.

- Data section: `empirics/_data/_results`.
- Main VAR figures and MAT intermediates: `empirics/var_inputs/_results`.
- Main, appendix-support, and robustness counterfactual outputs:
  `empirics/policy_counterfactuals/_results`.
- Post-ZLB extension outputs:
  `extensions/post_zlb_2019/empirics/**/_results/post_zlb_2019q2_swanson`.

After a stage finishes, `run_release` checks that every manifest object for
that stage exists and is non-empty. It also checks that production `_results`
folders do not contain non-manifest files.

## McKay-Wolf Code Basis

This package builds on the McKay-Wolf replication files for "What Can
Time-Series Regressions Tell Us About Policy Counterfactuals?":
`https://github.com/ckwolf92/policy_cnfctls`. The adapted routines and
implementation patterns are documented in `THIRD_PARTY_NOTICES.md`, which
also reports the McKay-Wolf MIT license notice for those adapted portions of
the code.
