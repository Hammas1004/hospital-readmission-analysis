# Hospital Readmission Analysis

Which diabetic patients come back to hospital within 30 days, and where should a hospital focus to prevent it?

This project analyses **99,340 hospital stays from 130 US hospitals** using Python and SQL, and turns the results into recommendations a hospital could act on.

**Tools:** Python (pandas, matplotlib, scikit-learn), SQL (SQLite), Jupyter Notebook

**Notebooks:**
1. [Data cleaning](notebooks/01_data_cleaning.ipynb)
2. [Analysis](notebooks/02_analysis.ipynb): SQL results, charts and recommendations

---

## Key findings

| Finding | Result |
|---|---|
| Overall 30-day readmission rate | **11.4%** (11,314 of 99,340 stays) |
| Past inpatient stays are the strongest warning sign | 8.6% with none, **37.1% with 5 or more** |
| Discharge destination matters | Home 9.3%, **rehab / long-term care 24.2%** |
| Longer stays come back more often | 1–2 days 9.3%, 8–14 days 13.9% |
| A1C (blood sugar) testing is linked to fewer readmissions | Tested 9.9%, not tested 11.7% |
| A few diagnosis groups drive most readmissions | Circulatory + Respiratory + Diabetes = **53%** |
| Readmissions repeat | 21.6% if the previous stay was readmitted, 15.5% if not |

![Readmission rate by past inpatient stays](images/01_prior_inpatient.png)

![Readmission rate by discharge destination](images/02_discharge.png)

---

## Recommendations

1. **Flag patients with 2+ inpatient stays in the past year** when they are admitted. They are under 15% of stays but are readmitted at 18–37%.
2. **Add discharge planning for patients going to rehab or another facility**, such as a follow-up call within 7 days and a medication handover check.
3. **Make A1C testing routine** for diabetic inpatients. Only 17% of stays had it done.
4. **Start with circulatory, respiratory and diabetes patients**, since they account for over half of all readmissions.

---

## How I did it

**1. Cleaning** (`01_data_cleaning.ipynb`)
- Converted `?` to proper missing values
- Dropped `weight` (97% missing) and `payer_code` (40% missing)
- Removed 2,423 stays that ended in death or hospice, because those patients cannot be readmitted and would make the rate look lower than it is
- Grouped about 700 diagnosis codes into 9 groups and 26 discharge codes into 7 groups
- Created the target: readmitted within 30 days (yes / no)

**2. SQL analysis** (`sql/readmission_analysis.sql`)

11 queries, from simple group-bys to:
- `RANK()` to rank diagnosis groups by risk
- `ROW_NUMBER()` in a CTE to find the top 3 specialties in each age band
- `LAG()` to check if one readmission makes the next more likely
- `SUM() OVER` running totals to show which diagnoses make up most readmissions

**3. Charts** (`02_analysis.ipynb`), saved in `images/`

**4. Simple risk score** (`02_analysis.ipynb`)

A basic logistic regression on each patient's first stay. It reaches an AUC of 0.64, and the 10% of patients it rates riskiest are readmitted at **17.9%, about twice the average (9.0%)**. The goal is not perfect prediction but helping a care team decide who to call first.

---

## Limitations

- The data is from 1999–2008 and from US hospitals, so practices may have changed
- Readmissions to hospitals outside the network are not recorded
- These are associations, not causes. For example, A1C testing may simply be a sign of better overall care

---

## How to run

1. Download the dataset from the link below and put `diabetic_data.csv` and `IDS_mapping.csv` in `data/raw/`
2. `pip install -r requirements.txt`
3. Open the notebooks in order: `01_data_cleaning`, then `02_analysis`

## Project structure

```
hospital-readmission-analysis/
├── data/raw/              # dataset goes here (not uploaded)
├── images/                # charts
├── notebooks/
│   ├── 01_data_cleaning.ipynb
│   └── 02_analysis.ipynb
├── sql/
│   └── readmission_analysis.sql
├── requirements.txt
└── README.md
```

## Data source

[Diabetes 130-US Hospitals for Years 1999–2008](https://archive.ics.uci.edu/dataset/296/diabetes+130-us+hospitals+for+years+1999-2008), UCI Machine Learning Repository (CC BY 4.0).
Strack, B. et al. (2014). *Impact of HbA1c Measurement on Hospital Readmission Rates.* BioMed Research International.

---

**Hammas Ahmed Siddiqui** | [LinkedIn](https://www.linkedin.com/in/hammas-ahmed-siddiqui/) | [GitHub](https://github.com/Hammas1004)
