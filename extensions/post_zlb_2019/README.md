# Post-ZLB 2019 Extension

This retained appendix extension reproduces only the Swanson
forward-guidance/target results imported by the thesis.

Standalone run from the repository root in MATLAB:

```matlab
addpath(fullfile(pwd, 'extensions', 'post_zlb_2019'))
run_post_zlb_extension
```

The public release command calls this through:

```matlab
addpath(pwd)
run_release('extension')
```

Retained inputs and outputs:
- input dataset: `empirics/_data/data_post_ZLB_extension.csv`
- VAR intermediates: `IS_oil_var_post_zlb_2019.mat`,
  `IS_mp_post_zlb_2019_fg_target.mat`
- thesis-visible figures/tables listed in
  `../../THESIS_OUTPUT_MANIFEST.csv`

LSAP, policy-first, macro-first, McKay-Wolf-analog, shadow-candidate, and
raw source-build materials are archived outside this release.
