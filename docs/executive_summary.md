# Executive Summary: Hospital Operations, Cost and Payer Coverage

AnalystLab Africa Experience Lab, Week 3, Track A: Data Analytics. Dashboard built in Power BI on data cleaned in SQL Server. Every figure below was checked against an independent calculation.

## Purpose

To give hospital operations and finance managers one validated view of encounter activity, claim costs, payer coverage and procedure use, and to point out where the numbers can mislead. The data covers one hospital, from 2 January 2011 to 5 February 2022.

## Headline numbers

| Measure | Value |
|---|---|
| Encounters | 27,891 |
| Patients | 974 |
| Total claim cost | 101,514,375.52 |
| Average claim cost (median) | 3,639.68 (278.58) |
| Payer coverage recorded | 31,097,506.99, which is 30.63% of claim cost |
| Encounters with zero recorded coverage | 13,586 (48.71%) |
| Encounters lasting over 24 hours | 75 (0.27%) |
| Procedure records | 47,701 across 157 procedure types, linked to 52.6% of encounters |

## Key findings

1. **Most activity is outpatient-type.** Ambulatory encounters are 44.95% of the total, and ambulatory, outpatient and urgent care together are about 81%. Inpatient stays are only 4.07%.
2. **Cost is concentrated.** The average claim (3,639.68) is far above the median (278.58), and the top 1% of encounters hold 14.5% of all claim cost. Ambulatory care brings the largest share of cost (35.7%). Urgent care brings 23.0% of cost from 13.14% of encounters, and inpatient has the highest average claim (7,761.35).
3. **Volume peaked in 2014 and 2021.** Yearly encounters rose to 3,885 in 2014 and 3,530 in 2021. **One month, February 2014, holds 1,179 encounters, which is 30.3% of that year**, against a typical month of about 199. The data does not explain it.
4. **Payers cover under a third of recorded cost, and the coverage data is uneven.** Medicaid (94.01%), Dual Eligible (89.25%), Medicare (77.96%) and Blue Cross Blue Shield (69.10%) show high coverage. UnitedHealthcare, Aetna, Humana, Cigna and Anthem show 0.00% to 0.15%, with 91% to 100% of their encounters at zero coverage. This looks like a recording gap, not necessarily unpaid care.
5. **Nearly half of all claim cost sits on the NO_INSURANCE payer.** It holds 49,259,290.16, which is 48.5% of the total, with no coverage recorded.
6. **Payer cost differences are large.** Medicaid has the highest average claim (6,205.22) and Dual Eligible the lowest (1,696.19). Payers differ in their mix of encounter classes, so this may reflect case mix, not payer behaviour.
7. **Frequent procedures are cheap; expensive ones are rare.** The most frequent are screenings and assessments at a flat base cost of 431.00. Among procedures performed at least 30 times, the highest average base cost is Electrical cardioversion (1,383 times, 25,903.11).
8. **Long encounters are rare and some look like errors.** 75 encounters last over 24 hours (58 are inpatient). Four last more than a year, the longest about 5.1 years.

## Recommendations

**1. Fix how payer coverage is recorded before using it for financial decisions.**
- *Finding:* five commercial payers show 91% to 100% zero-coverage encounters and almost no recorded coverage, while public payers show 78% to 94%.
- *Action:* ask the data owner for payment or remittance records for those payers and rerun the coverage analysis. Until then, report coverage only for payers with recorded payments.
- *Benefit:* a reliable view of who pays, and no wrong conclusion that care went unpaid.
- *Limitation:* the data cannot show whether the gap is missing records or real non-payment.

**2. Review the cost carried by the NO_INSURANCE payer.**
- *Finding:* it holds 48.5% of claim cost (49,259,290.16) and 8,807 encounters, with no coverage recorded.
- *Action:* with finance, break these encounters down by class and year, and check whether patients could be matched to a payer or a funding programme.
- *Benefit:* a clearer picture of financial exposure and of where billing or eligibility checks could help.
- *Limitation:* claim cost is a recorded charge, not money received or the hospital's own cost, and the data gives no reason why a patient had no insurance.

**3. Review the small number of very expensive claims, starting with urgent care and inpatient.**
- *Finding:* the top 1% of encounters hold 14.5% of all cost. Urgent care averages 6,369.16 but its median is only 142.58, so a few claims drive its average. Inpatient averages 7,761.35.
- *Action:* list the highest-cost claims in those two classes and check them for coding, billing or data-entry problems, and for cost drivers worth managing.
- *Benefit:* effort goes to the few encounters that move total cost most.
- *Limitation:* the data has no diagnosis or clinical detail, so no clinical conclusion can be drawn and the review cannot confirm whether a claim is wrong.

**4. Confirm the February 2014 spike and the extreme durations before using them as a benchmark.**
- *Finding:* February 2014 has 1,179 encounters (30.3% of 2014), and four encounters last over a year.
- *Action:* ask the source system owner whether these are real activity, a bulk load or errors, and add simple checks (stop before start, durations over 30 days).
- *Benefit:* a cleaner baseline for capacity planning.
- *Limitation:* the data cannot say what caused either pattern.

## Data limitations and metrics that could mislead

- **Zero coverage is not the same as uninsured.** 8,807 of the 13,586 are on the NO_INSURANCE payer, and the other 4,779 name a payer.
- **Averages hide skew.** Claim cost and duration are dominated by a few extreme values, so the median is shown next to the average.
- **2022 is a partial year** (to 5 February), and so is 2011 at the start.
- **Procedures cover only 52.6% of encounters,** and procedures with few occurrences give unreliable averages, so a minimum of 30 is used.
- **One hospital only,** so there is no comparison with other organisations.
- **Amounts have no stated currency,** so no currency symbol is shown.
- **Findings show associations, not causes,** and make no clinical claims.

## Validation

- The headline figures were reproduced three ways: a Python read of the files, SQL Server queries and Power BI. They agree exactly (for example 27,891 encounters, 101,514,375.52 claim cost, 13,586 zero-coverage encounters).
- Filter tests passed for Year 2014, class inpatient, payer Medicaid, and Year 2014 with inpatient: encounters, patients, claim cost, payer coverage and zero-coverage counts all matched the expected values.
- All table links were tested for orphan rows (0 found), and the dashboard contains no names, addresses or coordinates.
