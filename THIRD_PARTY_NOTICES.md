# Third-Party Notices

This thesis replication package adapts selected routines and implementation
patterns from the McKay-Wolf policy-counterfactual replication code:

- Alisdair McKay and Christian K. Wolf, "What Can Time-Series Regressions
  Tell Us About Policy Counterfactuals?"
- Replication repository: `https://github.com/ckwolf92/policy_cnfctls`

The adapted material is used to implement the Bayesian VAR helper,
recursive-IRF construction, feasible policy-counterfactual projection, and
finite-span optimal-policy benchmark. The thesis release changes the data,
shock design, rule menu, robustness workflow, documentation, and retained
post-ZLB extension.

The McKay-Wolf replication repository includes the following MIT License
notice, retained here for the adapted portions of the code.

```text
MIT License

Copyright (c) 2023 Christian Wolf

Permission is hereby granted, free of charge, to any person obtaining a copy
of this software and associated documentation files (the "Software"), to deal
in the Software without restriction, including without limitation the rights
to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
copies of the Software, and to permit persons to whom the Software is
furnished to do so, subject to the following conditions:

The above copyright notice and this permission notice shall be included in all
copies or substantial portions of the Software.

THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
SOFTWARE.
```

The external plotting helper `jbfill.m` is retained with its own notice in
`empirics/_auxiliary_functions/jbfill_license.txt`.
