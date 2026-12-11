# Fitness-Related ER Visits: Where Gym Risk Concentrates

An analysis of six years of U.S. emergency room data on weight lifting and exercise equipment, built with MySQL and Power BI, with recommendations for a gym operator.

![Overview page](images/overview.png)

## Question

Where do emergency room visits tied to weight lifting and exercise equipment concentrate, and where should a gym operator focus limited safety effort? The recommendations are written for a hypothetical gym owner. No real organization was involved.

## Data and method

- **Source:** CPSC National Electronic Injury Surveillance System (NEISS), archived annual data for 2019 to 2024. About 2 million hospital ER records across all consumer products.
- **Scope:** I kept records coded to weight lifting or exercise equipment (25,085 sample cases). I set aside the general exercise code, which is mostly walking and running, and treated combat sports as out of scope for this version.
- **SQL (MySQL):** loaded the raw files into a text-only staging table, repaired year labels and a handful of malformed rows, filtered to fitness product codes, converted data types, and decoded coded fields (body part, diagnosis, location, disposition) with lookup tables built from the CPSC coding manual.
- **Categories:** a large share of diagnoses are free text ("other/not stated"), so I grouped them with keyword rules. I also grouped how each visit happened (strain or overuse, fall or trip, dropped or struck by a weight, contact with equipment, medical event, rhabdomyolysis) from the narrative text. Each rule set was checked against random samples of narratives. The categories are approximate.
- **National estimates:** NEISS is a sample of hospitals, so each record carries a weight. Summing the weights gives national estimates: about 973,000 ER visits over the six years (roughly 162,000 a year). Raw record counts are not national figures.
- **Dashboard:** three pages in Power BI (overview, who and where, severity).

## Findings

1. **Trend.** Estimated visits fell about 31% in 2020, recovered by 2023, and reached about 212,000 in 2024, roughly 26% above 2019. Part of the 2024 increase comes from how CPSC recalibrates sample weights each year, so the direction is reliable but the exact size is less certain.
2. **Strain and overuse dominate.** Strain, overuse, and pain during exercise account for just over half of visits, concentrated in adults 18 to 49 (shoulder, back, and chest). Among visits with a known location, about 70% happened at a recreation facility.
3. **Medical events are small but severe.** Chest pain, fainting, and heart rhythm problems are about 5% of visits, but about 28% of them end in admission, transfer to another hospital, or death. That is roughly a quarter of all serious outcomes. They skew older: over half are in people 50 and up.
4. **Rhabdomyolysis** (muscle breakdown from overexertion) is under 1% of visits, but about 65% of cases are serious.
5. **Falls are more often a home problem.** About half of falls with a known location happened at home.
6. **Dropped weights** are common in the narratives but rarely serious (about 2.6% of those visits).

"Serious" means the patient was admitted, transferred to another hospital, or died.

## Recommendations

1. **Coaching and programming for adults 18 to 49**, focused on the shoulder, back, and chest, since strain is the largest category and mostly happens at facilities.
2. **AEDs on site and staff emergency training**, because medical events are a small share of visits but a large share of serious outcomes.
3. **Onboarding and return-to-training guidance** for members coming back after time off, to reduce rhabdomyolysis.

**Cost context.** ER treatment alone for this scope costs roughly $100 million a year nationally, using an average of about $615 per ER visit (AHRQ HCUP). This excludes inpatient stays and lost work, and the cost falls on patients and insurers, not on gyms.

## Limitations

- These are ER visits, not injury rates. I do not know how many people were exercising, so I cannot say which activity is riskiest.
- About 40% of cases have no recorded location. The recreation facility category includes fields and parks as well as gyms.
- Diagnosis and "how it happened" categories come from keyword rules and are approximate.
- NEISS records outcomes, not safety measures. The data cannot show whether any intervention would reduce visits or severity, so the recommendations are a judgment based on where visits and severity concentrate.
- Medical events are associated with exercise, not necessarily caused by it.

## How I would test the recommendations

Run a six-month pilot at one gym, with a comparison gym, and track incident reports, emergency calls, and member complaints.

## Dashboard

![Who and where](images/who_and_where.png)
![Severity](images/severity.png)

A PDF export of the full dashboard is in `neiss_dashboard.pdf`.

## Repository contents

```
README.md
neiss_dashboard.pdf
sql/neiss_pipeline.sql             full pipeline, run in order
powerbi/neiss_fitness_injuries.pbix
powerbi/neiss_theme.json
data/neiss_core_gym.csv            25,085 sample cases used by the dashboard
images/                            dashboard screenshots
```

## How to reproduce

1. Download the NEISS archived annual data (2019 to 2024, tab-delimited) and the data dictionary from the CPSC website. The raw files are not included here because of their size.
2. Run `sql/neiss_pipeline.sql` in order in MySQL 8, replacing the file paths in Step 2. The final check should return 25,085 sample cases, about 972,776 national visits, and 1,496 serious sample cases.
3. Open `powerbi/neiss_fitness_injuries.pbix`, or load `data/neiss_core_gym.csv` into Power BI. National figures are `SUM(weight)`, not row counts.

## Data sources

- U.S. Consumer Product Safety Commission, National Electronic Injury Surveillance System (NEISS), including the NEISS coding manual.
- Agency for Healthcare Research and Quality, Healthcare Cost and Utilization Project (HCUP), for the average cost of an ER visit.

## Tools

MySQL 8, Power BI Desktop
