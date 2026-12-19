# Formal Credit and Self-Employment Earnings in Peru

**Evidence from ENAHO, 2024–2025 | Replication code in Stata**

This research project examines whether individuals who began reporting a formal loan in 2025 experienced larger changes in monthly self-employment earnings than individuals who reported no formal loan in either year. It combines household-survey data construction, OLS, propensity score matching (PSM), difference-in-differences (DID), and PSM-DID.

The repository provides an entirely Stata-based workflow from the four original ENAHO modules to the analytical dataset and econometric results. It does not distribute household microdata or the underlying manuscript.

## Run the analysis

Tested successfully in Stata/MP 17.0. The scripts specify Stata version 14.0 compatibility, but earlier installations have not been tested. Requires `psmatch2` and `pstest` (installed from SSC by the original analysis script if absent). See [data acquisition](data/README.md) for the exact source files and folder structure.

Open Stata, change the working directory to this project, and run:

```stata
do master.do
```

The first script constructs `data/processed/BASE.dta`; the second performs the original analysis. The log is written to `outputs/reproduction.log`. No Python, R or manual modification of the dataset is needed.

To build the dataset only:

```stata
do code/00_build.do
```

To run the econometric analysis only:

```stata
do code/01_analysis.do
```

To verify against a locally retained historical copy of `BASE.dta`:

```stata
do code/02_verify.do "data/processed/BASE.dta" "C:/Trabajo/BASE.dta"
```

Do not use the generated file as the reference for the comparison.

## Project structure

| File | Purpose |
|---|---|
| `master.do` | End-to-end workflow and log |
| `code/00_build.do` | Within-year merge, longitudinal linkage, sample selection, real earnings and covariates |
| `code/01_analysis.do` | Descriptive analysis, OLS, PSM, DID and PSM-DID |
| `code/02_verify.do` | Optional comparison with the original analytical dataset |
| `data/README.md` | Source files and acquisition instructions |
| `data/snapshot_manifest.csv` | Expected source file names, byte sizes and SHA-256 fingerprints |
| `docs/METODO.md` | Variables, linkage rules and interpretation |
| `docs/VERIFICACION.md` | Independent reconstruction checks and expected aggregate results |

## Results and interpretation

The historical snapshot yields 2,475 individuals observed twice (4,950 observations and 44 variables); the descriptive and estimation samples comprise 1,907 and 1,903 individuals respectively. Adjusted estimates do not establish a positive causal effect of formal credit on earnings. Loan status refers to contemporaneous reporting of a loan, not a precisely dated random treatment.

The analysis is unweighted and the panel is selected from people working in non-agricultural self-employment or as employers in both years. This is not a nationally representative treatment-effect estimate. With one pre-treatment period, parallel pre-trends cannot be assessed; PSM-DID does not remove time-varying unobserved confounding. The matching standard errors in the original script are approximate.

## Replication status

The complete workflow was executed successfully in Stata/MP 17.0 on 18 December 2026. The resulting dataset was compared with the historical reference by individual and year: all 217,800 cells (4,950 observations × 44 variables), including missing values, matched exactly. OLS/DID estimates and matching point estimates were also checked independently. The local Stata log records successful completion of the analysis, including the matching and DID tables. The private reference dataset and execution log are not distributed. See [verification](docs/VERIFICACION.md).

Source microdata and locally generated datasets are not tracked by Git. Obtain them directly from INEI.
