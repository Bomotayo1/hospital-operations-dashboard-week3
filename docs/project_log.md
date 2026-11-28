# Project log: Hospital Operations, Cost and Patient Flow

**AnalystLab Africa Experience Lab · Week 3 · Track A: Data Analytics**

This is the step-by-step record of the analysis: what I checked, what I found, what went wrong and how it was fixed. Every number comes from a SQL query, an independent calculation or a dashboard check. For the short version, read the [README](../README.md) or the [executive summary](executive_summary.md).

**Contents**
1. [Business problem and success criteria](#1-business-problem-and-success-criteria)
2. [Datasets and data-quality findings](#2-datasets-and-data-quality-findings)
3. [Method](#3-method)
4. [SQL answers](#4-sql-answers)
5. [Dashboard and KPI definitions](#5-dashboard-and-kpi-definitions)
6. [Validation](#6-validation)
7. [Mistakes and fixes](#7-mistakes-and-fixes)
8. [How the SQL was written](#8-how-the-sql-was-written)
9. [Limitations](#9-limitations)

---

## 1. Business problem and success criteria

**The problem.** A hospital wants to understand how its encounters are spread across classes, how much each encounter costs, how much of that cost payers cover, and which procedures are used most. The question: *where are the hospital's activity and money concentrated, and where are the operational and financial pressure points?*

**Intended users:** hospital operations and finance managers. **Decisions supported:** which encounter classes need capacity and budget attention, where uncovered cost is highest, which payers have the costliest encounters, and which procedures drive volume or cost.

**Success criteria** (set before the analysis, all met):
1. Each headline KPI in Power BI matches an independent SQL result exactly.
2. Class counts add up to 27,891 and costs by class add up to the overall total.
3. With at least three filter selections, every card equals the SQL result for the same filter.
4. Every KPI has a written definition another analyst can follow.
5. No patient name, address or coordinate appears in the dashboard, screenshots or repository.
6. At least three recommendations, each with the finding, action, benefit and limitation.

## 2. Datasets and data-quality findings

| File | Rows | Columns | Use |
|---|---|---|---|
| encounters.csv | 27,891 | 14 | Main fact table |
| patients.csv | 974 | 20 | Patient-level counts only (identifying columns not loaded) |
| procedures.csv | 47,701 | 9 | Procedure frequency and base cost |
| payers.csv | 10 | 7 | Payer names |
| organizations.csv | 1 | 8 | The one hospital in the data |

The supplied `create_hospital_db.sql` is written for MySQL and begins by dropping a database called `hospital_db`, so it was **not run**. The files were imported into a new, separate SQL Server database.

| # | Finding | Evidence | Decision |
|---|---|---|---|
| 1 | Two identical patient files | Same checksum | Used one |
| 2 | Dictionary lists fields the file lacks | Middle and FIPS County Code are not in the patient file | Not relied on |
| 3 | No duplicate rows or IDs | 0 duplicated rows; all IDs unique | Nothing removed |
| 4 | All foreign keys intact | 0 orphan rows in every link | Joins are safe |
| 5 | Dates are ISO text with T and Z | All parse. Range 2 Jan 2011 to 5 Feb 2022; 2022 is partial | Converted in SQL; 2022 labelled partial |
| 6 | Extreme durations | Median 15 minutes; 75 encounters (0.27%) over 24 hours; 4 over a year; longest about 5.1 years | Kept and flagged; median used, not the average |
| 7 | Zero claim cost on some encounters | 89 encounters have a claim cost of 0 but a base cost above 0 | Kept and flagged |
| 8 | Costs are very skewed | Mean 3,639.68, median 278.58, maximum 641,882.70; top 1% hold 14.5% of cost | Median shown beside the average |
| 9 | **Zero payer coverage is ambiguous** | 13,586 encounters (48.71%); 8,807 on the NO_INSURANCE payer, 4,779 on a named payer | Counted and split by payer; not called uninsured |
| 10 | Procedure codes with several descriptions | 157 codes, 163 descriptions; 4 codes affected | Grouped by code |
| 11 | Rare procedures distort averages | 47 of 163 descriptions occur fewer than 10 times | Minimum of 30 occurrences for cost rankings |
| 12 | Expected blanks | Encounter reason blank on 70.1%; procedure reason 77.5%; death date blank on 820 patients | Left blank, not filled |
| 13 | Many encounters have no procedure | 13,221 (47.4%) | Procedure analysis covers only part of the activity |
| 14 | Personal data | The patient file holds names, addresses and coordinates | Left out of the model, dashboard, screenshots and repository |

No row was removed and no missing value was filled in.

## 3. Method

**Import.** Each CSV was imported with SSMS Import Flat File, every column as text, nulls allowed, no key. Row counts match the files.

**Inspection in SQL** (all matched an independent Python read of the files): IDs unique (27,891 · 974 · 10 · 1); 0 orphan rows; first start 2011-01-02 and last start 2022-02-05; 0 bad dates; 75 encounters over 24 hours; 0 negative durations; total claim cost 101,514,375.52; total payer coverage 31,097,506.99; 13,586 zero-coverage encounters; 89 zero claim costs; 0 non-numeric values.

**Clean tables** (raw tables never changed):

| Table | Rows | What it holds |
|---|---|---|
| encounters_clean | 27,891 | Dates converted; costs as DECIMAL; start year; duration in hours; flags for over 24 hours, zero coverage and zero claim cost |
| patients_clean | 974 | Patient ID, birth year, gender, race, ethnicity, marital status, deceased flag. **No names, addresses, ZIP codes, coordinates or exact birth dates** |
| payers_clean | 10 | Payer ID and name |
| organizations_clean | 1 | Name, city, state |
| procedures_clean | 47,701 | Encounter, patient, procedure code, base cost, start time |
| procedure_dim | 157 | One row per procedure code with its most common description |

**Power BI model.** Four relationships, each one to many with the filter running from the one side: payers → encounters, patients → encounters, encounters → procedures, procedure_dim → procedures. The organisation table has one row and is not linked.

## 4. SQL answers

| # | Question | Result | What it means |
|---|---|---|---|
| 1 | Encounter volumes over time | 2011 1,336 · 2012 2,106 · 2013 2,495 · 2014 3,885 · 2015 2,469 · 2016 2,451 · 2017 2,360 · 2018 2,292 · 2019 2,228 · 2020 2,519 · 2021 3,530 · 2022 220 (adds up to 27,891) | Peaks in 2014 and 2021. 2022 covers only to 5 Feb. February 2014 alone has 1,179 encounters |
| 2 | Share by encounter class | ambulatory 44.95% · outpatient 22.59% · urgentcare 13.14% · emergency 8.33% · wellness 6.92% · inpatient 4.07% | Nearly half are ambulatory; outpatient-type classes are about 81% |
| 3 | Over 24 hours | 75 of 27,891 (0.27%) | Rare; 58 are inpatient |
| 4 | Claim cost by class | Totals: ambulatory 36,283,440.84 · urgentcare 23,349,349.96 · outpatient 14,094,967.12 · emergency 10,750,051.53 · inpatient 8,809,134.34 · wellness 8,227,431.73. Averages: inpatient 7,761.35 · urgentcare 6,369.16 · emergency 4,629.65 · wellness 4,260.71 · ambulatory 2,894.11 · outpatient 2,237.30 | Urgent care brings 23.0% of cost from 13.14% of encounters; its median is only 142.58, so a few claims drive the average |
| 5 | Payer coverage and zero coverage | Coverage 31,097,506.99 (30.63% of cost); 13,586 zero-coverage encounters (48.71%) | Payers cover under a third of recorded cost; zero coverage is not the same as uninsured |
| 6 | Most frequent procedures | Assessment of health and social care needs 4,596 · Hospice care 4,098 · Depression screening 3,804 · Depression screening using PHQ-2 3,614 · Assessment of substance use 2,906 · Renal dialysis 2,746 · and four more | Mostly screenings at a flat base cost of 431.00; renal dialysis is the most frequent costly procedure |
| 7 | Highest average base cost (30+ times) | Electrical cardioversion 1,383 at 25,903.11 · Percutaneous mechanical thrombectomy 57 at 20,228.04 · Colonoscopy 424 at 11,841.99 · Subcutaneous immunotherapy 54 at 11,835.50 · Combined chemotherapy and radiation therapy 444 at 11,796.39 | Without the minimum, the top item is Admit to ICU, performed only 5 times |
| 8 | Average claim cost by payer | Medicaid 6,205.22 · NO_INSURANCE 5,593.20 · Anthem 4,236.81 · Humana 3,269.30 · Blue Cross Blue Shield 3,245.58 · Cigna Health 2,996.95 · UnitedHealthcare 2,848.34 · Aetna 2,767.05 · Medicare 2,167.55 · Dual Eligible 1,696.19 | May reflect case mix, not payer behaviour |

**Findings found while building the dashboard:** payer coverage as a share of claim cost is Medicaid 94.01%, Dual Eligible 89.25%, Medicare 77.96%, Blue Cross Blue Shield 69.10%, and only 0.00% to 0.15% for UnitedHealthcare, Aetna, Humana, Cigna and Anthem. The NO_INSURANCE payer holds 49,259,290.16, which is 48.5% of all claim cost.

## 5. Dashboard and KPI definitions

Four pages (Overview, Classes, Cost, Procedures) with a page navigator and Year, Encounter class and Payer slicers, synced across pages. All values below are for all data with no filter.

| KPI | Definition | DAX | Value |
|---|---|---|---|
| Total Encounters | Number of encounter records | `COUNTROWS(encounters_clean)` | 27,891 |
| Unique Patients | Distinct patients with an encounter | `DISTINCTCOUNT(encounters_clean[patient_id])` | 974 |
| Total Claim Cost | Sum of recorded total claim cost | `SUM(encounters_clean[total_claim_cost])` | 101,514,375.52 |
| Average Claim Cost | Total claim cost divided by encounters | `DIVIDE([Total Claim Cost],[Total Encounters])` | 3,639.68 |
| Median Claim Cost | Middle claim cost | `MEDIAN(encounters_clean[total_claim_cost])` | 278.58 |
| Total Payer Coverage | Sum of recorded payer coverage | `SUM(encounters_clean[payer_coverage])` | 31,097,506.99 |
| Coverage % of Cost | Coverage divided by claim cost | `DIVIDE([Total Payer Coverage],[Total Claim Cost])` | 30.63% |
| Zero-Coverage Encounters | Encounters with recorded coverage of exactly 0 | `SUM(encounters_clean[is_zero_coverage])` | 13,586 |
| Zero-Coverage % | Zero-coverage encounters divided by all encounters | `DIVIDE([Zero-Coverage Encounters],[Total Encounters])` | 48.71% |
| Encounters Over 24h | Stop more than 24 hours after start, both valid | `SUM(encounters_clean[is_over_24h])` | 75 |
| Over-24h % | Over-24h divided by all encounters | `DIVIDE([Encounters Over 24h],[Total Encounters])` | 0.27% |
| Procedures Performed | Number of procedure records | `COUNTROWS(procedures_clean)` | 47,701 |
| Avg Base Cost (30+ only) | Average procedure base cost, only for procedures performed 30 times or more | `IF([Procedures Performed] >= 30, [Avg Procedure Base Cost])` | see Q7 |

Calculated column: `Month Start = DATE(YEAR(encounters_clean[start_dt]), MONTH(encounters_clean[start_dt]), 1)`, used for the monthly trend.

## 6. Validation

Headline figures were reproduced three ways (a Python read of the files, SQL Server and Power BI) and agree exactly. Filter tests on the dashboard, all matching the expected values:

| Filter | Encounters | Patients | Total claim cost | Payer coverage | Zero-coverage | Procedures |
|---|---|---|---|---|---|---|
| None | 27,891 | 974 | 101,514,375.52 | 31,097,506.99 | 13,586 | 47,701 |
| Year 2014 | 3,885 | 630 | 12,011,662.17 | 3,551,728.21 | 1,979 | 6,279 |
| Class inpatient | 1,135 | 153 | 8,809,134.34 | 3,688,764.95 | 551 | |
| Payer Medicaid | 1,443 | 113 | 8,954,131.02 | 8,417,973.72 | 5 | |
| Year 2014 and inpatient | 118 | 48 | 995,517.12 | 271,159.65 | 74 | |

**Metrics that could mislead:** zero coverage (mixes uninsured, denied and unrecorded); average claim cost and duration (a few extreme values); highest-average procedures (unreliable without a minimum count); 2022 volume (five weeks of data); procedure analysis (only 52.6% of encounters have a procedure).

## 7. Mistakes and fixes

| What went wrong | How it was found | Fix |
|---|---|---|
| My first queries for Q1 and Q2 used raw-table names (`encounters`, `encounterclass`) | The raw table has no `start_dt` and its class column is spelled differently | Used `encounters_clean` and `encounter_class` |
| The Overview chart called Encounters by Month added the same calendar month across all years | The twelve values added up to 27,891, which showed it was a seasonal total, and February 2014 alone has 1,179 encounters | Replaced it with a chart using a Month Start column (134 points) |
| The yearly line chart dropped sharply in 2022 | 2022 holds only five weeks of data | Changed to a column chart with 2022 marked as partial |
| The highest-average-cost table showed only 2 rows | The Top 10 filter and the minimum-30 filter were applied separately | Added a measure that returns the average only for 30+ occurrences and ranked on it |
| Default field-name chart titles and payer charts needing a scroll | Visual review | Renamed titles and resized charts |
| Costs were first formatted with a currency symbol | The data states no currency | Symbol removed |

## 8. How the SQL was written

| Query | Who wrote it |
|---|---|
| Q1 and Q2 | Written by me, then corrected (table and column names) |
| Inspection checks, clean-table scripts, Q3 to Q8 | Supplied to me, then run and checked by me |

## 9. Limitations

- One hospital only. 2011 and 2022 are partial years.
- Claim cost is a recorded amount, not money received or the hospital's own cost; no currency is stated.
- Zero coverage may mean uninsured, a denied claim or missing data.
- Procedures cover only 52.6% of encounters.
- The data has no refund or denial reasons and no diagnoses, so findings show associations, not causes, and make no clinical claims.
