# Data Construction

This note documents the runtime data contract behind the thesis release. The thesis itself reports the economically relevant source lineage and quarterly treatment in the appendix table "Data Construction and Source Lineage." This file adds the machine-readable column names, support ranges, and release-level construction details used by the replication package.

## Runtime File

Baseline input file:

`empirics/_data/_data.csv`

The baseline runtime file is a frozen quarterly dataset. The release code reads this file directly and does not rebuild the upstream source files. Missing macroeconomic observations are not imputed. Missing policy-shock observations are preserved in the runtime file and are set to zero only inside the monetary-policy VAR after the retained estimation window has been selected.

## Baseline Columns

| Runtime column | Thesis object | Use in thesis | Source lineage | Treatment | Available support |
|---|---|---|---|---|---|
| `rgdp_bea` | Real GDP level used to construct \(y_t\) | Oil VAR outcome, policy VAR outcome, loss variable | BEA real GDP via FRED `GDPC1` | Level series transformed in release code to annualized quarterly log growth, \(400 \Delta \log(Y_t^R)\) | 1947Q1-2019Q4 |
| `gdpdef_bea` | GDP deflator level used to construct \(\pi_t\) | Oil VAR outcome, policy VAR outcome, loss variable | BEA GDP deflator via FRED `GDPDEF` | Level series transformed in release code to annualized quarterly log growth, \(400 \Delta \log(P_t^{BEA})\) | 1947Q1-2019Q4 |
| `ffr` | Federal funds rate \(i_t\) | Oil and policy VAR instrument | FRED `FEDFUNDS`, retained from the McKay-Wolf replication dataset | Retained in levels and used in percent | 1954Q3-2015Q3 |
| `lpcom` | Commodity-price control \(p_t^{com}\) | Policy-VAR control | Ramey (2016) replication series `LPCOM`, retained through the McKay-Wolf replication dataset | Retained as quarterly McKay-Wolf series; upstream construction averages monthly Ramey observations to quarter; used in log-level form | 1959Q1-2013Q1 |
| `kanzig_oil_news_qavg` | Kanzig oil-news shock \(\varepsilon_t^o\) | Non-policy disturbance | Kanzig oil-supply-news replication materials | Monthly oil-news series averaged to quarter; not re-estimated and not re-standardized | 1975Q1-2019Q4 |
| `mp1_tc` | Gertler-Karadi shock proxy \(\nu_t^{GK}\) | Monetary-policy shock span | Ramey (2016) replication series `mp1_tc`, retained through the McKay-Wolf replication dataset | Retained as quarterly McKay-Wolf series; upstream construction averages monthly Ramey observations to quarter; original units retained. Early missing values are preserved in the runtime file and zero-filled only inside the monetary-policy VAR. | 1988Q4-2012Q2 |
| `rr_3` | Romer-Romer shock \(\nu_t^{RR}\) | Monetary-policy shock span | Updated Romer-Romer `resid_full` series, retained through the McKay-Wolf replication dataset | Retained in original quarterly units | 1969Q1-2007Q4 |
| `ad` | Aruoba-Drechsel shock | Robustness-only alternative policy span | Aruoba-Drechsel replication lineage retained through the McKay-Wolf replication dataset | Retained as quarterly McKay-Wolf series; upstream construction averages monthly observations to quarter; original units retained. Early missing values are zero-filled only inside the robustness monetary-policy VAR. | 1982Q4-2008Q3 |
| `mar_svariv` | Miranda-Agrippino-Ricco shock | Robustness-only alternative policy span | Miranda-Agrippino-Ricco structural-VAR instrumental-variable posterior-median shock retained through the McKay-Wolf replication dataset | Retained in original quarterly units. Early missing values are zero-filled only inside the robustness monetary-policy VAR. | 1980Q1-2014Q4 |

## Exact McKay-Wolf Copies

The following baseline runtime columns are numerically identical to the corresponding columns in `policy_cnfctls-main/empirics/_data/_data.csv` wherever both files have non-missing observations:

- `ffr`
- `lpcom`
- `rr_3`
- `mp1_tc`
- `ad`
- `mar_svariv`

The thesis-specific baseline additions are `rgdp_bea`, `gdpdef_bea`, and `kanzig_oil_news_qavg`.

## Main Estimation Window

The main sample is 1975Q1-2007Q4. Within that window:

- `rgdp_bea`, `gdpdef_bea`, `ffr`, `lpcom`, `rr_3`, and `kanzig_oil_news_qavg` are observed throughout after the transformations needed for estimation.
- `mp1_tc` is observed from 1988Q4 onward, leaving 55 missing observations in the main sample.
- The runtime file preserves these missing values; the zero-fill approximation is applied only inside the monetary-policy VAR after sample selection.

## Robustness Alternative Policy Span

The robustness policy-span check replaces the main Gertler-Karadi/Romer-Romer pair with `ad` and `mar_svariv`. Over 1975Q1-2007Q4, these series require 31 and 20 early zero-filled observations, respectively. The oil VAR, macro-variable definitions, rule definitions, and loss metric are otherwise held fixed.

## Post-ZLB Extension

The retained post-ZLB extension uses a separate frozen file:

`extensions/post_zlb_2019/empirics/_data/data_post_ZLB_extension.csv`

That extension is not part of the main result. It reuses the Kanzig oil-news series and BEA macroeconomic levels, replaces the federal funds rate with the Wu-Xia shadow federal funds rate, and replaces the main monetary-policy shock pair with Swanson forward-guidance and target-rate shocks. The file keeps only `date`, `shadow_wx`, `lpcom`, `kanzig_oil_news_qavg`, `rgdp_bea`, `gdpdef_bea`, `sw_target`, and `sw_fg`. Its support starts in 1993Q4 so the release code can compute 1994Q1 real GDP growth and GDP-deflator inflation from levels, and it ends in 2019Q2. LSAP shock files are not retained in this code/data release.
