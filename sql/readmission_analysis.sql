-- Hospital readmission analysis (SQLite)
-- Table: encounters  (created in notebooks/01_data_cleaning.ipynb)
-- One row = one hospital stay. readmitted_30d = 1 if the patient came back within 30 days.


-- 1. Overall picture
SELECT
    COUNT(*)                                AS total_encounters,
    COUNT(DISTINCT patient_nbr)             AS total_patients,
    SUM(readmitted_30d)                     AS readmitted_30d,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM encounters;


-- 2. Readmission rate by age group
SELECT
    age_group,
    COUNT(*)                                AS encounters,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM encounters
GROUP BY age_group
ORDER BY age_group;


-- 3. Primary diagnosis groups, ranked by readmission rate
--    (only groups with at least 1,000 stays so small groups don't top the list by chance)
SELECT
    primary_diagnosis,
    COUNT(*)                                AS encounters,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct,
    RANK() OVER (ORDER BY AVG(readmitted_30d) DESC) AS risk_rank
FROM encounters
GROUP BY primary_diagnosis
HAVING COUNT(*) >= 1000;


-- 4. Does a history of past inpatient stays predict readmission?
SELECT
    CASE
        WHEN number_inpatient = 0 THEN '0'
        WHEN number_inpatient = 1 THEN '1'
        WHEN number_inpatient = 2 THEN '2'
        WHEN number_inpatient BETWEEN 3 AND 4 THEN '3-4'
        ELSE '5+'
    END                                     AS prior_inpatient_stays,
    COUNT(*)                                AS encounters,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM encounters
GROUP BY prior_inpatient_stays
ORDER BY MIN(number_inpatient);


-- 5. Length of stay buckets
SELECT
    CASE
        WHEN time_in_hospital <= 2 THEN '1-2 days'
        WHEN time_in_hospital <= 4 THEN '3-4 days'
        WHEN time_in_hospital <= 7 THEN '5-7 days'
        ELSE '8-14 days'
    END                                     AS length_of_stay,
    COUNT(*)                                AS encounters,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM encounters
GROUP BY length_of_stay
ORDER BY MIN(time_in_hospital);


-- 6. Where patients go after discharge
SELECT
    discharge_group,
    COUNT(*)                                AS encounters,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM encounters
GROUP BY discharge_group
ORDER BY readmit_rate_pct DESC;


-- 7. Was HbA1c tested? And did the team change the diabetes medication?
--    The original study's point: testing A1C is only useful if someone acts on it.
SELECT
    CASE WHEN a1c_tested = 1 THEN 'Tested' ELSE 'Not tested' END   AS a1c,
    CASE WHEN med_changed = 1 THEN 'Changed' ELSE 'No change' END   AS medication,
    COUNT(*)                                AS encounters,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM encounters
GROUP BY a1c, medication
ORDER BY a1c, medication;


-- 8. Top 3 medical specialties by readmission rate inside each age band
--    (CTE + window function, specialties need 200+ stays in that band)
WITH specialty_rates AS (
    SELECT
        CASE
            WHEN age_group IN ('0-10', '10-20', '20-30', '30-40') THEN 'Under 40'
            WHEN age_group IN ('40-50', '50-60') THEN '40-59'
            WHEN age_group IN ('60-70', '70-80') THEN '60-79'
            ELSE '80+'
        END                                 AS age_band,
        medical_specialty,
        COUNT(*)                            AS encounters,
        AVG(readmitted_30d)                 AS readmit_rate
    FROM encounters
    WHERE medical_specialty <> 'Unknown'
    GROUP BY age_band, medical_specialty
    HAVING COUNT(*) >= 200
),
ranked AS (
    SELECT
        *,
        ROW_NUMBER() OVER (PARTITION BY age_band ORDER BY readmit_rate DESC) AS rn
    FROM specialty_rates
)
SELECT age_band, medical_specialty, encounters, ROUND(100.0 * readmit_rate, 2) AS readmit_rate_pct
FROM ranked
WHERE rn <= 3
ORDER BY age_band, rn;


-- 9. Frequent flyers: do patients with many stays in the data get readmitted more?
--    (window COUNT gives each row its patient's total number of stays)
WITH patient_visits AS (
    SELECT
        patient_nbr,
        readmitted_30d,
        COUNT(*) OVER (PARTITION BY patient_nbr) AS total_stays
    FROM encounters
)
SELECT
    CASE WHEN total_stays >= 5 THEN '5+' ELSE CAST(total_stays AS TEXT) END AS stays_per_patient,
    COUNT(DISTINCT patient_nbr)             AS patients,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM patient_visits
GROUP BY stays_per_patient
ORDER BY MIN(total_stays);


-- 10. Did the previous stay end in a 30-day readmission? (LAG over each patient's visits)
--     Shows whether a readmission makes the next one more likely.
WITH visits AS (
    SELECT
        patient_nbr,
        readmitted_30d,
        LAG(readmitted_30d) OVER (PARTITION BY patient_nbr ORDER BY visit_number) AS prev_readmitted
    FROM encounters
)
SELECT
    CASE prev_readmitted WHEN 1 THEN 'Previous stay readmitted' ELSE 'Previous stay not readmitted' END AS previous_stay,
    COUNT(*)                                AS encounters,
    ROUND(100.0 * AVG(readmitted_30d), 2)   AS readmit_rate_pct
FROM visits
WHERE prev_readmitted IS NOT NULL
GROUP BY previous_stay;


-- 11. Share of all 30-day readmissions coming from each diagnosis group
--     (running total shows how few groups make up most of the problem)
WITH by_diag AS (
    SELECT primary_diagnosis, SUM(readmitted_30d) AS readmissions
    FROM encounters
    GROUP BY primary_diagnosis
)
SELECT
    primary_diagnosis,
    readmissions,
    ROUND(100.0 * readmissions / SUM(readmissions) OVER (), 1) AS share_pct,
    ROUND(100.0 * SUM(readmissions) OVER (ORDER BY readmissions DESC)
                / SUM(readmissions) OVER (), 1)                AS cumulative_share_pct
FROM by_diag
ORDER BY readmissions DESC;
