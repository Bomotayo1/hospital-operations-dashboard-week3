# Hospital Operations, Cost and Payer-Coverage Dashboard

**AnalystLab Africa Experience Lab · Week 3 · Track A: Data Analytics**
Tools: SQL Server (SSMS) · Power BI Desktop · DAX

> Where are a hospital's activity and money concentrated, and where are the operational and financial pressure points?

Full step-by-step record: **[docs/project_log.md](docs/project_log.md)** · One-page summary for managers: **[docs/executive_summary.md](docs/executive_summary.md)**

---

## 1. The business problem

A hospital wants to understand its encounter volumes, encounter costs, payer coverage and procedure use. This project cleans the supplied records in SQL Server, answers eight operational questions with SQL, and presents them in a four-page Power BI dashboard with filters. The intended users are hospital operations and finance managers. The data covers **one hospital, from 2 January 2011 to 5 February 2022**.

## 2. Headline results

| Measure | Value |
|---|---|
| Encounters | **27,891** |
| Patients | **974** |
| Total claim cost | **101,514,375.52** |
| Average claim cost (median) | 3,639.68 (278.58) |
| Payer coverage recorded | 31,097,506.99, which is **30.63%** of claim cost |
| Encounters with zero recorded coverage | **13,586 (48.71%)** |
| Encounters lasting over 24 hours | **75 (0.27%)** |
| Procedure records | 47,701 across 157 procedure types, linked to 52.6% of encounters |

## 3. Dashboard

Four pages with a page navigator and Year, Encounter class and Payer slicers (synced across pages).

| Page | Contents |
|---|---|
| **Overview** | Total Encounters, Unique Patients, Total Claim Cost, Average Claim Cost, Coverage % of Cost, Zero-Coverage % · encounters by month and by year · Encounters Over 24h |
| **Classes** | Encounters by class · average and median claim cost by class · total claim cost by class · encounters over 24h by class |
| **Cost** | Payer coverage, claim cost and zero-coverage cards · average claim cost, coverage % and zero-coverage encounters by payer · payer table |
| **Procedures** | Procedure types and procedures performed · top 10 most frequent procedures · highest average base cost (procedures performed 30+ times) |

![Overview page](images/01_overview.png.png)

![Classes page](images/02_class.png.png)

![Cost page](images/03_cost.png.png)

![Procedures page](images/04_procedures.png.png)

## 4. Data, model and method

Source files: `encounters.csv` (27,891 rows), `patients.csv` (974), `procedures.csv` (47,701), `payers.csv` (10), `organizations.csv` (1) and the data dictionary. Raw data is not included in this repository.

Every file was imported into a new SQL Server database as text, so that bad values could be found instead of blocking the import. The raw tables were never changed. Six clean tables were built with `SELECT ... INTO`: `encounters_clean`, `patients_clean`, `payers_clean`, `organizations_clean`, `procedures_clean` and `procedure_dim` (one row per procedure code, because four codes carry more than one description). The Power BI model has four relationships, each one to many: payers → encounters, patients → encounters, encounters → procedures and procedure_dim → procedures.

## 5. Data-quality findings

| Finding | What I did |
|---|---|
| Two identical patient files | Used one |
| Dictionary lists fields (Middle, FIPS County Code) that the patient file does not have | Did not rely on them |
| No duplicate rows or IDs; every table link has 0 orphan rows | Nothing removed |
| Timestamps are ISO text (`2011-01-02T09:26:36Z`) | Converted in SQL |
| 75 encounters last over 24 hours; 4 last over a year (longest about 5.1 years) | Kept and flagged; median used, not average duration |
| 89 encounters have a zero claim cost although their base cost is above zero | Kept and flagged |
| Costs are very skewed (mean 3,639.68, median 278.58; top 1% of encounters hold 14.5% of cost) | Average shown next to median |
| **Zero coverage is ambiguous**: 8,807 of 13,586 are on the NO_INSURANCE payer, 4,779 name a payer | Reported as a count and split by payer; not called uninsured |
| 4 procedure codes carry more than one description; 47 of 163 descriptions occur fewer than 10 times | Grouped by code; minimum of 30 occurrences for cost rankings |
| Procedures link to only 52.6% of encounters | Stated on the dashboard |
| `patients.csv` holds names, addresses and coordinates | **Left out of the model, dashboard, screenshots and repository** |

## 6. Validation

The headline figures were reproduced three ways: a Python read of the files, SQL Server queries and Power BI. Filter tests were run on the dashboard:

| Filter | Encounters | Patients | Total claim cost | Payer coverage | Zero-coverage |
|---|---|---|---|---|---|
| None | 27,891 | 974 | 101,514,375.52 | 31,097,506.99 | 13,586 |
| Year 2014 | 3,885 | 630 | 12,011,662.17 | 3,551,728.21 | 1,979 |
| Class inpatient | 1,135 | 153 | 8,809,134.34 | 3,688,764.95 | 551 |
| Payer Medicaid | 1,443 | 113 | 8,954,131.02 | 8,417,973.72 | 5 |
| Year 2014 and inpatient | 118 | 48 | 995,517.12 | 271,159.65 | 74 |

All rows matched. Two dashboard problems were found and fixed during review (a chart that added calendar months across years, and a Top 10 filter that hid most rows). They are recorded in the project log.

## 7. Recommendations

1. **Fix how payer coverage is recorded before using it for financial decisions.** Five commercial payers show 91% to 100% zero-coverage encounters and almost no recorded coverage, while Medicaid, Medicare and Dual Eligible show 78% to 94%.
2. **Review the cost carried by the NO_INSURANCE payer.** It holds 48.5% of claim cost (49,259,290.16).
3. **Review the few very expensive claims, starting with urgent care and inpatient.** The top 1% of encounters hold 14.5% of cost.
4. **Confirm the February 2014 spike and the extreme durations before using them as benchmarks.** February 2014 holds 1,179 encounters, which is 30.3% of that year.

Each recommendation, with its action, benefit and limitation, is in the [executive summary](docs/executive_summary.md).

## 8. Limitations

- One hospital only. 2011 and 2022 are partial years (2022 runs to 5 February).
- Claim cost is a recorded amount, not money received or the hospital's own cost, and no currency is stated, so none is shown.
- Zero coverage may mean uninsured, a denied claim or missing data; the file cannot tell.
- Procedures cover only part of the encounters.
- Findings show associations, not causes, and make no clinical claims.

## 9. Privacy

The patient file contains names, addresses and coordinates. The data looks synthetic, but it was handled as real: those columns stay in a local raw table and are not in the Power BI model, the screenshots or this repository. `patients_clean` holds only a patient ID, birth year, gender, race, ethnicity, marital status and a deceased flag.

## 10. Repository structure

```
├── README.md
├── sql/
│   └── HospitalOps_Week3.sql         # inspection, clean tables, questions Q1 to Q8
├── powerbi/
│   ├── Hospital_Operations_Dashboard.pbix
│   └── Hospital_Theme.json           # Power BI theme
├── images/                           # dashboard pages and validation screenshots
└── docs/
    ├── project_log.md                # step-by-step log, KPI definitions, validation
    └── executive_summary.md
```

## 11. How to reproduce

1. In SQL Server, create a new empty database (do not use the supplied MySQL setup script, which drops a database called `hospital_db`).
2. Import each CSV with **Import Flat File**, all columns as `nvarchar(MAX)`. Name the tables `encounters`, `procedures`, `payers`, `organizations` and `patients_raw`.
3. Run [sql/HospitalOps_Week3](HospitalOps_Week3.sql) Part 2 builds the clean tables (run it once).
4. Open the [PowerBI file](powerbi/HospitalOps.pbix) in Power BI Desktop and point the data source at your server and database. Apply the theme with View › Themes › Browse for themes.

## 12. How I worked

I wrote and ran the SQL checks myself and compared every result with an independent source. Where a query was supplied to me, or corrected after an error, the [project log](docs/project_log.md) says so.

## Author

**Babatunde Omotayo** · AnalystLab Africa Experience Lab, Track A: Data Analytics
[LinkedIn Profile](https://www.linkedin.com/in/omotayo-babatunde)

#AnalystLabAfrica
