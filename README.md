
<!-- README.md is generated from README.Rmd.
Please edit that file and rerun in R `rmarkdown::render('README.Rmd')` or run `just render` in a Terminal -->

# diabetes-algo

This is the code and configuration for `diabetes-algo`, which is an R
reusable action for the OpenSAFELY framework.

The action implements two diabetes adjudication algorithms. Users choose
which one to run with the `--algorithm` argument:

| `--algorithm`        | Algorithm                           | Input variables | Diabetes types (variable `cat_diabetes`)     |
| -------------------- | ----------------------------------- | --------------- | -------------------------------------------- |
| `Eastwood` (default) | Eastwood algorithm (Figure 1 below) | 21              | GDM, T2DM, T1DM, DM\_other, DM\_unlikely     |
| `DDSC`               | DDSC algorithm (Figure 2 below)     | 14              | T2DM, T1DM, DM\_other, DM\_NOS, DM\_unlikely |

The value is case-insensitive (e.g. `--algorithm=ddsc` also works). If
`--algorithm` is not provided, the action runs the Eastwood algorithm,
so existing projects keep working unchanged. The two algorithms need
different input variables. The arguments for each are listed in the
sections below.

## Choosing the algorithm

The algorithm can be chosen at the command line:

``` yaml
diabetes_algo:
  run: diabetes-algo:[version] --algorithm=DDSC --df_input=input.csv
```

or with an `algorithm` key in the `config:`:

``` yaml
diabetes_algo:
  run: diabetes-algo:[version]
  config:
      algorithm: DDSC
      df_input: input.csv
```

`df_input` can be a .csv, .csv.gz, .rds, .arrow or .feather file in the
`output/` directory.

## Eastwood algorithm (`--algorithm=Eastwood`, default)

The Eastwood pipeline:

  - Loads and double-checks 21 input variables
  - Runs the diabetes adjudication algorithm (Figure 1 below) to define
    the following Diabetes types:
      - Gestational, Type 2, Type 1, Other, Unlikely (variable
        `cat_diabetes`: `GDM`, `T2DM`, `T1DM`, `DM_other`,
        `DM_unlikely`)
  - Besides the categorical type variable, it provides the diagnosis
    date for each type. The default choice of diagnosis date sources for
    each type is:
      - `gestationaldm_date`: First date from GDM clinical codes
      - `t2dm_date`: First date from T1DM clinical codes, T2DM clinical
        codes, unspecific diabetes clinical codes, and diabetes
        medication codes
      - `t1dm_date`: First date from T1DM clinical codes, T2DM clinical
        codes, unspecific diabetes clinical codes, and diabetes
        medication codes
      - `otherdm_date`: First date from T1DM clinical codes, T2DM
        clinical codes, unspecific diabetes clinical codes, diabetes
        medication codes, and diabetes-specific procedure codes
  - Version 0.0.10 allows users to change the above-mentioned default
    choice of diagnosis date sources and define their own sources, see
    arguments `gestationaldm_date_sources`, `t1dm_date_sources`,
    `t2dm_date_sources`, `otherdm_date_sources`
  - The output dataset is saved to `output/Eastwood/`

## DDSC algorithm (`--algorithm=DDSC`)

The DDSC pipeline:

  - Loads and double-checks 14 input variables
  - Runs the DDSC diabetes adjudication algorithm (Figure 2 below) to
    define the following Diabetes types:
      - Type 2, Type 1, Other, Not otherwise specified (NOS), Unlikely
        (variable `cat_diabetes`: `T2DM`, `T1DM`, `DM_other`, `DM_NOS`,
        `DM_unlikely`)
      - Unlike the Eastwood algorithm, DDSC has no separate gestational
        diabetes category, and it distinguishes diabetes of other
        specified aetiology (`DM_other`) from diabetes not otherwise
        specified (`DM_NOS`)
  - Besides the categorical type variable, it provides one diagnosis
    date (variable `diabetes_diag_date`): the first date of any diabetes
    diagnosis code (T1DM, T2DM, Other, NOS) or of the first of two
    consecutive high HbA1c readings, if more than a year before the
    first diabetes code. It is missing for `DM_unlikely`
  - The output dataset is saved to `output/DDSC/`

## Annotated flowchart (`--flowchart=TRUE`, optional)

Both algorithms can also save an annotated version of their flowchart,
showing how many patients follow each arrow (with the % of the patients
entering that step) and end up in each final category. It is off by
default; switch it on with `--flowchart=TRUE` (or `flowchart: TRUE` in
the `config:`).

Two files are written to `output/Eastwood/` or `output/DDSC/`, named
after `--df_output` and the algorithm (e.g. `data_processed.csv.gz` with
`--algorithm=DDSC` gives):

  - `data_processed_DDSC_flowchart.svg`: the annotated flowchart, with
    the date it was generated and the reference of the algorithm
  - `data_processed_DDSC_flowchart_counts.csv`: the underlying counts,
    which output checkers need alongside the figure

Both are disclosure-safe and can be declared as `moderately_sensitive`
outputs: all counts and denominators use midpoint 6 rounding
(`roundmid_any(x, to = 6)`, see the [OpenSAFELY SDC
guidance](https://docs.opensafely.org/outputs/sdc/)), and percentages
are derived from the rounded counts. The code is in
`analysis/functions/fn_flowchart.R`; the flowchart templates and the
list of arrows are in `analysis/Eastwood/flowchart/` and
`analysis/DDSC/flowchart/`.

``` yaml
diabetes_algo:
  run: diabetes-algo:[version] --algorithm=DDSC --df_input=input.arrow --flowchart=TRUE
  needs:
  - generate_dataset
  outputs:
    highly_sensitive:
      csv.gz: output/DDSC/data_processed.csv.gz
    moderately_sensitive:
      flowchart: output/DDSC/data_processed_DDSC_flowchart.svg
      flowchart_counts: output/DDSC/data_processed_DDSC_flowchart_counts.csv
```

## Usage

The input variables/arguments/options to the action are specified using
the flags style (i.e., `--argname=argvalue`). Below, you find a detailed
description of each input variable for each algorithm, including
examples for codelists to use when defining these variables in the
OpenSAFELY dataset definition. IMPORTANT: The used codelists here are
just examples. Users have to double-check these. Important is to adhere
to the specified source (primary or secondary care) where these
codelists should come from. Copy-paste the argument names into your yaml
and map them to your input variable names. The value of each argument is
the name of the corresponding column in your input dataset
(e.g. `--birth_date=dob`); if your column already has the default name,
the argument can be left out. The placeholder after `=` in the lists
below shows the format expected in that column: `YYYY-MM-DD` for dates,
`INTEGER` for counts, `NUMERIC` for measurements (HbA1c in mmol/mol),
and `CATEGORICAL` for ethnicity (allowed values are listed in its
description). Example dataset definitions that define all input
variables can be found here:

  - Eastwood (21 input variables):
    [analysis/dataset\_definition\_Eastwood.py](https://github.com/opensafely-actions/diabetes-algo/blob/main/analysis/dataset_definition_Eastwood.py)
  - DDSC (14 input variables):
    [analysis/dataset\_definition\_DDSC.py](https://github.com/opensafely-actions/diabetes-algo/blob/main/analysis/dataset_definition_DDSC.py)

### Eastwood arguments

    Usage: diabetes-algo:[version] [options]
    
    
    Options:
    --df_input=FILENAME.CSV
    Input dataset: .csv, .csv.gz, .rds, .arrow or .feather file, assumed to be
    within the directory 'output' [default input.csv]
    
    --remove_helper=TRUE/FALSE
    Logical, indicating whether all helper variables (tmp_ and step_) are removed
    [default TRUE]
    
    --flowchart=TRUE/FALSE
    Logical, indicating whether the annotated flowchart (number of patients
    following each arrow, midpoint 6 rounded) is saved as <df_output
    name>_Eastwood_flowchart.svg and <df_output name>_Eastwood_flowchart_counts.csv
    in output/Eastwood [default FALSE]
    
    --birth_date=YYYY-MM-DD
    Birth date [default birth_date]
    
    --ethnicity_cat=CATEGORICAL
    Ethnicity, in 6 categories, coded as follows: White, Mixed, Asian, Black,
    Other, Unknown. Guidance: https://pubmed.ncbi.nlm.nih.gov/38987774/ [default
    ethnicity_cat]
    
    --t1dm_date=YYYY-MM-DD
    First type 1 DM diagnosis date, from both primary (e.g.
    https://www.opencodelists.org/codelist/nhsd-primary-care-domain-refsets/dmtype1_cod/2d672380/)
    and secondary (e.g.
    https://www.opencodelists.org/codelist/bristol/type-1-diabetes-icd10/4c7d263c/)
    care [default t1dm_date]
    
    --tmp_t1dm_primarycare_date=YYYY-MM-DD
    First type 1 DM diagnosis date, from primary care only [default
    tmp_t1dm_primarycare_date]
    
    --tmp_t1dm_count_num=INTEGER
    Count of all recorded Type 1 DM diagnosis codes, from both primary and
    secondary care [default tmp_t1dm_count_num]
    
    --t2dm_date=YYYY-MM-DD
    First type 2 DM diagnosis date, from both primary (e.g.
    https://www.opencodelists.org/codelist/nhsd-primary-care-domain-refsets/dmtype2_cod/3ae4e34e/)
    and secondary (e.g.
    https://www.opencodelists.org/codelist/bristol/type-2-diabetes-icd10/58a5f4da/)
    care [default t2dm_date]
    
    --tmp_t2dm_primarycare_date=YYYY-MM-DD
    First type 2 DM diagnosis date, from primary care only [default
    tmp_t2dm_primarycare_date]
    
    --tmp_t2dm_count_num=INTEGER
    Count of all recorded Type 2 DM diagnosis codes, from both primary and
    secondary care [default tmp_t2dm_count_num]
    
    --otherdm_date=YYYY-MM-DD
    First other/unspecified DM diagnosis date, i.e. diabetes of other specified
    aetiology or not otherwise specified (NOS), from both primary (e.g.
    https://www.opencodelists.org/codelist/bristol/diabetes-of-other-specified-aetiology/7be94cb0/
    and
    https://www.opencodelists.org/codelist/bristol/diabetes-not-otherwise-specified/30baf311/)
    and secondary (e.g.
    https://www.opencodelists.org/codelist/bristol/diabetes-not-otherwise-specified-icd10/658c9971/)
    care [default otherdm_date]
    
    --tmp_otherdm_count_num=INTEGER
    Count of all recorded other/unspecified DM diagnosis codes, from both primary
    and secondary care [default tmp_otherdm_count_num]
    
    --gestationaldm_date=YYYY-MM-DD
    First gestational DM diagnosis date, from both primary (e.g.
    https://www.opencodelists.org/codelist/nhsd-primary-care-domain-refsets/gestdiab_cod/247ec712/)
    and secondary (e.g.
    https://www.opencodelists.org/codelist/bristol/gestational-diabetes-icd10/41831973/)
    care [default gestationaldm_date]
    
    --tmp_poccdm_date=YYYY-MM-DD
    First Non-diagnostic DM code date, from primary care (e.g.
    https://www.opencodelists.org/codelist/user/hjforbes/nondiagnostic-diabetes-codes/50f30a3b/)
    only [default tmp_poccdm_date]
    
    --tmp_poccdm_primarycare_count_num=INTEGER
    Count of all recorded Non-diagnostic DM codes, from primary care only [default
    tmp_poccdm_primarycare_count_num]
    
    --tmp_max_hba1c_mmol_mol_num=NUMERIC
    Maximum HbA1c value recorded in query period, in mmol/mol (e.g.
    https://www.opencodelists.org/codelist/opensafely/glycated-haemoglobin-hba1c-tests-numerical-value/5134e926/)
    from primary care only [default tmp_max_hba1c_mmol_mol_num]
    
    --tmp_max_hba1c_date=YYYY-MM-DD
    First maximum HbA1c value date, from primary care only [default
    tmp_max_hba1c_date]
    
    --tmp_insulin_dmd_date=YYYY-MM-DD
    First insulin drug date variable, from primary care (e.g.
    https://www.opencodelists.org/codelist/opensafely/insulin-medication/2020-04-26/)
    only [default tmp_insulin_dmd_date]
    
    --tmp_antidiabetic_drugs_dmd_date=YYYY-MM-DD
    First antidiabetic drug (any, except insulin) date, from primary care (e.g.
    https://www.opencodelists.org/codelist/opensafely/antidiabetic-drugs/2020-07-16/)
    only [default tmp_antidiabetic_drugs_dmd_date]
    
    --tmp_nonmetform_drugs_dmd_date=YYYY-MM-DD
    First antidiabetic drug (any, except insulin and metformin) date, from primary
    care (e.g.
    https://www.opencodelists.org/codelist/bristol/non-metformin-oral-antidiabetic/683f5967/)
    only [default tmp_nonmetform_drugs_dmd_date]
    
    --tmp_diabetes_medication_date=YYYY-MM-DD
    First antidiabetic drug date, i.e. minimum of tmp_insulin_dmd_date and
    tmp_antidiabetic_drugs_dmd_date [default tmp_diabetes_medication_date]
    
    --tmp_first_diabetes_diag_date=YYYY-MM-DD
    First diabetes diagnosis date variable, i.e. minimum of t1dm_date, t2dm_date,
    otherdm_date, gestationaldm_date, tmp_poccdm_date,
    tmp_nonmetform_drugs_dmd_date, and tmp_diabetes_medication_date [default
    tmp_first_diabetes_diag_date]
    
    --gestationaldm_date_sources=DIAGNOSIS_DATE_SOURCES
    Choose which dates are the source to define the baseline date for Gestational
    DM (minimum of these). Options: t2dm_date, t1dm_date, gestationaldm_date,
    otherdm_date, tmp_diabetes_medication_date, tmp_max_hba1c_date (If >= 47.5
    mmol/mol, see step 7), tmp_poccdm_date (If > 5 process codes, see step 7)
    [default gestationaldm_date]
    
    --t1dm_date_sources=DIAGNOSIS_DATE_SOURCES
    Choose which dates are the source to define the baseline date for Type 1 DM
    (minimum of these). Options: t2dm_date, t1dm_date, gestationaldm_date,
    otherdm_date, tmp_diabetes_medication_date, tmp_max_hba1c_date (If >= 47.5
    mmol/mol, see step 7), tmp_poccdm_date (If > 5 process codes, see step 7)
    [default t2dm_date,t1dm_date,otherdm_date,tmp_diabetes_medication_date]
    
    --t2dm_date_sources=DIAGNOSIS_DATE_SOURCES
    Choose which dates are the source to define the baseline date for Type 2 DM
    (minimum of these). Options: t2dm_date, t1dm_date, gestationaldm_date,
    otherdm_date, tmp_diabetes_medication_date, tmp_max_hba1c_date (If >= 47.5
    mmol/mol, see step 7), tmp_poccdm_date (If > 5 process codes, see step 7)
    [default t2dm_date,t1dm_date,otherdm_date,tmp_diabetes_medication_date]
    
    --otherdm_date_sources=DIAGNOSIS_DATE_SOURCES
    Choose which dates are the source to define the baseline date for Other DM
    (minimum of these). Options: t2dm_date, t1dm_date, gestationaldm_date,
    otherdm_date, tmp_diabetes_medication_date, tmp_max_hba1c_date (If >= 47.5
    mmol/mol, see step 7), tmp_poccdm_date (If > 5 process codes, see step 7)
    [default
    t2dm_date,t1dm_date,otherdm_date,tmp_diabetes_medication_date,tmp_max_hba1c_date,tmp_poccdm_date]
    
    --df_output=FILENAME.CSV.GZ
    Output dataset: .csv.gz or .rds file, assumed to be added to the directory
    'output/Eastwood' [default data_processed.csv.gz]
    
    --algorithm=EASTWOOD/DDSC
    Algorithm to run: Eastwood or DDSC (case-insensitive). If omitted, the action
    runs Eastwood
    
    --config=
    Config parsed from the YAML
    
    -h, --help
    Show this help message and exit

### DDSC arguments

    Usage: diabetes-algo:[version] [options]
    
    
    Options:
    --df_input=FILENAME.CSV
    Input dataset: .csv, .csv.gz, .rds, .arrow or .feather file, assumed to be
    within the directory 'output' [default input.csv]
    
    --remove_helper=TRUE/FALSE
    Logical, indicating whether all helper variables (tmp_ and step_) are removed
    [default TRUE]
    
    --flowchart=TRUE/FALSE
    Logical, indicating whether the annotated flowchart (number of patients
    following each arrow, midpoint 6 rounded) is saved as <df_output
    name>_DDSC_flowchart.svg and <df_output name>_DDSC_flowchart_counts.csv in
    output/DDSC [default FALSE]
    
    --birth_date=YYYY-MM-DD
    Birth date [default birth_date]
    
    --last_observable_date=YYYY-MM-DD
    Last observable date [default last_observable_date]
    
    --t1dm_date=YYYY-MM-DD
    Type 1 DM diagnosis date, from both primary (e.g.
    https://www.opencodelists.org/codelist/nhsd-primary-care-domain-refsets/dmtype1_cod/2d672380/)
    and secondary (e.g.
    https://www.opencodelists.org/codelist/bristol/type-1-diabetes-icd10/4c7d263c/)
    care [default t1dm_date]
    
    --t1dm_count_num=INTEGER
    Count of all recorded Type 1 DM diagnosis codes, from both primary and
    secondary care [default t1dm_count_num]
    
    --t2dm_date=YYYY-MM-DD
    Type 2 DM diagnosis date, from both primary (e.g.
    https://www.opencodelists.org/codelist/nhsd-primary-care-domain-refsets/dmtype2_cod/3ae4e34e/)
    and secondary (e.g.
    https://www.opencodelists.org/codelist/bristol/type-2-diabetes-icd10/58a5f4da/)
    care [default t2dm_date]
    
    --t2dm_count_num=INTEGER
    Count of all recorded Type 2 DM diagnosis codes, from both primary and
    secondary care [default t2dm_count_num]
    
    --otherdm_date=YYYY-MM-DD
    Diabetes of other specified aetiology diagnosis date, from primary care (e.g.
    https://www.opencodelists.org/codelist/bristol/diabetes-of-other-specified-aetiology/7be94cb0/)
    only [default otherdm_date]
    
    --nosdm_date=YYYY-MM-DD
    Diabetes not otherwise specified (NOS) diagnosis date, from both primary (e.g.
    https://www.opencodelists.org/codelist/bristol/diabetes-not-otherwise-specified/30baf311/)
    and secondary (e.g.
    https://www.opencodelists.org/codelist/bristol/diabetes-not-otherwise-specified-icd10/658c9971/)
    care [default nosdm_date]
    
    --two_consecutive_high_hba1c_date=YYYY-MM-DD
    Date of the first of two consecutive high HbA1c readings (>= 48 mmol/mol,
    within 2 years of each other), from primary care (e.g.
    https://www.opencodelists.org/codelist/opensafely/glycated-haemoglobin-hba1c-tests-numerical-value/5134e926/)
    only [default two_consecutive_high_hba1c_date]
    
    --insulin_date=YYYY-MM-DD
    Insulin drug date variable, from primary care (e.g.
    https://www.opencodelists.org/codelist/opensafely/insulin-medication/2020-04-26/)
    only [default insulin_date]
    
    --last_insulin_date=YYYY-MM-DD
    Last insulin date, from primary care (e.g.
    https://www.opencodelists.org/codelist/opensafely/insulin-medication/2020-04-26/)
    only [default last_insulin_date]
    
    --antidiabetic_drug_date=YYYY-MM-DD
    First antidiabetic drug date, from primary care (e.g.
    https://www.opencodelists.org/codelist/opensafely/antidiabetic-drugs/2020-07-16/)
    only [default antidiabetic_drug_date]
    
    --diabetes_medication_date=YYYY-MM-DD
    First antidiabetic drug date, i.e. minimum of insulin_date and
    antidiabetic_drug_date [default diabetes_medication_date]
    
    --first_diabetes_diag_or_high_hba1c_date=YYYY-MM-DD
    First diabetes diagnosis date variable [default
    first_diabetes_diag_or_high_hba1c_date]
    
    --df_output=FILENAME.CSV.GZ
    Output dataset: .csv.gz or .rds file, assumed to be added to the directory
    'output/DDSC' [default data_processed.csv.gz]
    
    --algorithm=EASTWOOD/DDSC
    Algorithm to run: Eastwood or DDSC (case-insensitive). If omitted, the action
    runs Eastwood
    
    --config=
    Config parsed from the YAML
    
    -h, --help
    Show this help message and exit

## Diabetes Adjudication Algorithm Flowcharts

### Eastwood

<div class="figure">

<img src="diabetes-algo_fig.png" alt="Flowchart of the Eastwood diabetes adjudication algorithm" width="720" />

<p class="caption">

Figure 1. Eastwood algorithm.

</p>

</div>

### DDSC

<div class="figure">

<img src="DDSC_algorithm_fig.png" alt="Flowchart of the DDSC diabetes adjudication algorithm" width="1700" />

<p class="caption">

Figure 2. DDSC algorithm (version 2.0).

</p>

</div>

## Example YAML

This action can be specified in the `project.yaml` with its options at
their default values as follows, where you should replace `[version]`
with the latest tag from
[here](https://github.com/opensafely-actions/diabetes-algo/tags), e.g.,
`v0.0.16`. Note that no space is allowed between `diabetes-algo:` and
`[version]`. This action can be run specifying input arguments as
follows (in YAML “\>” indicates to treat the subsequent nested lines as
a single line).

Eastwood:

``` yaml
generate_dataset_Eastwood:
    run: ehrql:v1 generate-dataset analysis/dataset_definition_Eastwood.py --output output/input_Eastwood.arrow
    outputs:
      highly_sensitive:
        dataset: output/input_Eastwood.arrow

diabetes_algo_Eastwood:
  run: >
    diabetes-algo:[version]
      --algorithm=Eastwood
      --df_input=input_Eastwood.arrow
      --birth_date=your_dob_date_variable
      --tmp_t1dm_primarycare_date=your_t1dm_from_primcare_date_variable
      --tmp_max_hba1c_mmol_mol_num=your_max_hba1c_num_variable
      --## more arguments
      --df_output=data_processed.csv.gz #or data_processed.rds
  needs:
  - generate_dataset_Eastwood
  outputs:
    highly_sensitive:
      csv.gz: output/Eastwood/data_processed.csv.gz #or data_processed.rds
```

DDSC:

``` yaml
generate_dataset_DDSC:
    run: ehrql:v1 generate-dataset analysis/dataset_definition_DDSC.py --output output/input_DDSC.arrow
    outputs:
      highly_sensitive:
        dataset: output/input_DDSC.arrow

diabetes_algo_DDSC:
  run: >
    diabetes-algo:[version]
      --algorithm=DDSC
      --df_input=input_DDSC.arrow
      --birth_date=your_dob_date_variable
      --last_observable_date=your_last_observable_date_variable
      --nosdm_date=your_diabetes_nos_date_variable
      --## more arguments
      --df_output=data_processed.csv.gz #or data_processed.rds
  needs:
  - generate_dataset_DDSC
  outputs:
    highly_sensitive:
      csv.gz: output/DDSC/data_processed.csv.gz #or data_processed.rds
```

Alternatively, the input arguments (including `algorithm`) can also be
specified using a `config:` key in the YAML as follows. Input arguments
specified in the config overwrite those specified at the command line.

``` yaml
diabetes_algo_via_config:
  run: diabetes-algo:[version]
  config:
      algorithm: DDSC
      df_input: input_DDSC.arrow
      birth_date: your_dob_date_variable
      nosdm_date: your_diabetes_nos_date_variable
      ## more arguments
      df_output: data_processed.csv.gz #or data_processed.rds
  needs:
  - generate_dataset_DDSC
  outputs:
    highly_sensitive:
      csv.gz: output/DDSC/data_processed.csv.gz #or data_processed.rds
```

For more information about reusable actions see
[here](https://docs.opensafely.org/actions-reusable/).

## Codelists

The example codelists used in the example dataset definitions are listed
in [codelists/codelists.txt](codelists/codelists.txt) and loaded in
[analysis/codelists.py](analysis/codelists.py). They are examples only:
please check that they suit your study, and use codes from the source
(primary or secondary care) given in the argument descriptions above.

## References

  - Eastwood algorithm: Eastwood SV, Mathur R, Atkinson M, et
    al. Algorithms for the Capture and Adjudication of Prevalent and
    Incident Diabetes in UK Biobank. PLoS One. 2016;11(9):e0162388.
    [doi:10.1371/journal.pone.0162388](https://doi.org/10.1371/journal.pone.0162388)
  - DDSC algorithm: BHF Data Science Centre, DDSC diabetes algorithm
    version 2.0:
    <https://bhfdsc-hds-phenotypes-diabetes.share.connect.posit.cloud>
    (see also
    [DDSC\_Algorithm\_Results\_V2\_0.pdf](DDSC_Algorithm_Results_V2_0.pdf))

## Repository structure

| Path                                   | Content                                                                                                                                                                                                                 |
| -------------------------------------- | ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| `action.yaml`                          | Reusable action definition: runs `analysis/data_process.R`                                                                                                                                                              |
| `analysis/data_process.R`              | Entry point: reads `--algorithm` and runs the selected pipeline                                                                                                                                                         |
| `analysis/Eastwood/`, `analysis/DDSC/` | Pipeline of each algorithm (`data_process_*.R`) and its functions (`functions/`), incl. the algorithm itself (`fn_diabetes_algorithm.R`), and the template and list of arrows of its annotated flowchart (`flowchart/`) |
| `analysis/functions/fn_flowchart.R`    | Shared code that builds the annotated flowchart (`--flowchart=TRUE`) of either algorithm                                                                                                                                |
| `analysis/dataset_definition_*.py`     | Example ehrQL dataset definitions that create all input variables for each algorithm                                                                                                                                    |
| `analysis/codelists.py`, `codelists/`  | Example codelists                                                                                                                                                                                                       |
| `project.yaml`                         | Example pipeline that runs both algorithms on dummy data                                                                                                                                                                |
| `README.Rmd`                           | Source of this README                                                                                                                                                                                                   |

# About the OpenSAFELY framework

The OpenSAFELY framework is a Trusted Research Environment (TRE) for
electronic health records research in the NHS, with a focus on public
accountability and research quality.

Read more at [OpenSAFELY.org](https://opensafely.org).

# Licences

As standard, research projects have a MIT license.
