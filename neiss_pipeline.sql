-- =====================================================================
-- NEISS fitness injury project: full pipeline (MySQL 8)
-- Source: CPSC NEISS archived annual data, 2019-2024 (tab-delimited)
-- Run the steps in order. Replace the file paths in Step 2.
-- Expected final check (Step 9): 25,085 cases | 972,776 national est. | 1,496 serious
-- =====================================================================

-- ---------------------------------------------------------------------
-- STEP 1: Database and raw staging table (everything loaded as text)
-- ---------------------------------------------------------------------
CREATE DATABASE IF NOT EXISTS neiss;
USE neiss;

CREATE TABLE stg_neiss_raw (
  CPSC_Case_Number   VARCHAR(20),
  Treatment_Date     VARCHAR(20),
  Age                VARCHAR(10),
  Sex                VARCHAR(5),
  Race               VARCHAR(5),
  Other_Race         VARCHAR(100),
  Hispanic           VARCHAR(5),
  Body_Part          VARCHAR(5),
  Diagnosis          VARCHAR(5),
  Other_Diagnosis    VARCHAR(100),
  Body_Part_2        VARCHAR(5),
  Diagnosis_2        VARCHAR(5),
  Other_Diagnosis_2  VARCHAR(100),
  Disposition        VARCHAR(5),
  Location           VARCHAR(5),
  Fire_Involvement   VARCHAR(5),
  Product_1          VARCHAR(10),
  Product_2          VARCHAR(10),
  Product_3          VARCHAR(10),
  Alcohol            VARCHAR(5),
  Drug               VARCHAR(5),
  Narrative_1        TEXT,
  Stratum            VARCHAR(5),
  PSU                VARCHAR(10),
  Weight             VARCHAR(20),
  source_year        INT
);

-- ---------------------------------------------------------------------
-- STEP 2: Load each year's file (run once per year, change path and year)
-- Requires local_infile enabled: SET GLOBAL local_infile = 1;
-- and OPT_LOCAL_INFILE=1 in the Workbench connection's Advanced tab.
-- Use forward slashes in paths. Do not load a file twice.
-- ---------------------------------------------------------------------
LOAD DATA LOCAL INFILE 'C:/path/to/neiss2019.tsv'
INTO TABLE stg_neiss_raw
FIELDS TERMINATED BY '\t'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(CPSC_Case_Number, Treatment_Date, Age, Sex, Race, Other_Race, Hispanic,
 Body_Part, Diagnosis, Other_Diagnosis, Body_Part_2, Diagnosis_2,
 Other_Diagnosis_2, Disposition, Location, Fire_Involvement, Product_1,
 Product_2, Product_3, Alcohol, Drug, Narrative_1, Stratum, PSU, Weight)
SET source_year = 2019;

LOAD DATA LOCAL INFILE 'C:/path/to/neiss2020.tsv'
INTO TABLE stg_neiss_raw
FIELDS TERMINATED BY '\t'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(CPSC_Case_Number, Treatment_Date, Age, Sex, Race, Other_Race, Hispanic,
 Body_Part, Diagnosis, Other_Diagnosis, Body_Part_2, Diagnosis_2,
 Other_Diagnosis_2, Disposition, Location, Fire_Involvement, Product_1,
 Product_2, Product_3, Alcohol, Drug, Narrative_1, Stratum, PSU, Weight)
SET source_year = 2020;

LOAD DATA LOCAL INFILE 'C:/path/to/neiss2021.tsv'
INTO TABLE stg_neiss_raw
FIELDS TERMINATED BY '\t'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(CPSC_Case_Number, Treatment_Date, Age, Sex, Race, Other_Race, Hispanic,
 Body_Part, Diagnosis, Other_Diagnosis, Body_Part_2, Diagnosis_2,
 Other_Diagnosis_2, Disposition, Location, Fire_Involvement, Product_1,
 Product_2, Product_3, Alcohol, Drug, Narrative_1, Stratum, PSU, Weight)
SET source_year = 2021;

LOAD DATA LOCAL INFILE 'C:/path/to/neiss2022.tsv'
INTO TABLE stg_neiss_raw
FIELDS TERMINATED BY '\t'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(CPSC_Case_Number, Treatment_Date, Age, Sex, Race, Other_Race, Hispanic,
 Body_Part, Diagnosis, Other_Diagnosis, Body_Part_2, Diagnosis_2,
 Other_Diagnosis_2, Disposition, Location, Fire_Involvement, Product_1,
 Product_2, Product_3, Alcohol, Drug, Narrative_1, Stratum, PSU, Weight)
SET source_year = 2022;

LOAD DATA LOCAL INFILE 'C:/path/to/neiss2023.tsv'
INTO TABLE stg_neiss_raw
FIELDS TERMINATED BY '\t'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(CPSC_Case_Number, Treatment_Date, Age, Sex, Race, Other_Race, Hispanic,
 Body_Part, Diagnosis, Other_Diagnosis, Body_Part_2, Diagnosis_2,
 Other_Diagnosis_2, Disposition, Location, Fire_Involvement, Product_1,
 Product_2, Product_3, Alcohol, Drug, Narrative_1, Stratum, PSU, Weight)
SET source_year = 2023;

LOAD DATA LOCAL INFILE 'C:/path/to/neiss2024.tsv'
INTO TABLE stg_neiss_raw
FIELDS TERMINATED BY '\t'
LINES TERMINATED BY '\r\n'
IGNORE 1 LINES
(CPSC_Case_Number, Treatment_Date, Age, Sex, Race, Other_Race, Hispanic,
 Body_Part, Diagnosis, Other_Diagnosis, Body_Part_2, Diagnosis_2,
 Other_Diagnosis_2, Disposition, Location, Fire_Involvement, Product_1,
 Product_2, Product_3, Alcohol, Drug, Narrative_1, Stratum, PSU, Weight)
SET source_year = 2024;

-- Verify: expect roughly 310k-360k rows per year
SELECT source_year, COUNT(*) FROM stg_neiss_raw GROUP BY source_year ORDER BY source_year;

-- ---------------------------------------------------------------------
-- STEP 3: Make year labels reliable (derive from the treatment date)
-- A handful of rows have shifted columns from a source-file formatting
-- glitch; these get year 0 and are excluded downstream.
-- Note: updating 1.6M rows can exceed Workbench's 30-second timeout.
-- Raise Edit > Preferences > SQL Editor > DBMS connection read timeout if needed.
-- ---------------------------------------------------------------------
SET SQL_SAFE_UPDATES = 0;

UPDATE stg_neiss_raw
SET source_year = CAST(RIGHT(Treatment_Date, 4) AS UNSIGNED)
WHERE Treatment_Date REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$';

UPDATE stg_neiss_raw
SET source_year = 0
WHERE Treatment_Date NOT REGEXP '^[0-9]{2}/[0-9]{2}/[0-9]{4}$';

SET SQL_SAFE_UPDATES = 1;

-- ---------------------------------------------------------------------
-- STEP 4: Clean table. Keep only fitness product codes (any of the three
-- product columns), drop broken rows, convert types, add activity flags.
-- Codes: 3265 weight lifting | 3277 exercise equipment | 3299 exercise
-- (no equipment; mostly walking/running) | 3257 martial arts | 1207 boxing
-- ---------------------------------------------------------------------
CREATE TABLE neiss_fitness AS
SELECT
  CPSC_Case_Number                           AS case_number,
  STR_TO_DATE(Treatment_Date, '%m/%d/%Y')    AS treatment_date,
  source_year                                AS yr,
  CAST(Age AS UNSIGNED)                      AS age,
  CAST(Sex AS UNSIGNED)                      AS sex,
  Body_Part, Diagnosis, Other_Diagnosis,
  Body_Part_2, Diagnosis_2, Other_Diagnosis_2,
  Disposition, Location,
  Product_1, Product_2, Product_3,
  Narrative_1                                AS narrative,
  CAST(Weight AS DECIMAL(12,4))              AS weight,
  (Product_1='3265' OR Product_2='3265' OR Product_3='3265') AS is_weightlifting,
  (Product_1='3277' OR Product_2='3277' OR Product_3='3277') AS is_equipment,
  (Product_1='3299' OR Product_2='3299' OR Product_3='3299') AS is_exercise,
  (Product_1='3257' OR Product_2='3257' OR Product_3='3257') AS is_martial_arts,
  (Product_1='1207' OR Product_2='1207' OR Product_3='1207') AS is_boxing
FROM stg_neiss_raw
WHERE source_year <> 0
  AND Stratum IN ('C','L','M','S','V')
  AND Weight REGEXP '^[0-9]+(\\.[0-9]+)?$'
  AND ( Product_1 IN ('3265','3277','3299','3257','1207')
     OR Product_2 IN ('3265','3277','3299','3257','1207')
     OR Product_3 IN ('3265','3277','3299','3257','1207') );

-- Expect 74,366 rows
SELECT COUNT(*) FROM neiss_fitness;

-- ---------------------------------------------------------------------
-- STEP 5: Diagnosis groups. Diagnosis code 71 ("other/not stated") is
-- ~43% of cases, so the free-text diagnosis is sorted by keyword rules.
-- Rules are approximate; report the share classified in the write-up.
-- ---------------------------------------------------------------------
ALTER TABLE neiss_fitness ADD COLUMN dx_group VARCHAR(20);

SET SQL_SAFE_UPDATES = 0;
UPDATE neiss_fitness
SET dx_group = CASE
  WHEN Diagnosis <> '71' THEN 'coded_dx'
  WHEN Other_Diagnosis IN ('NS','NO INJURY','NONE','NOT STATED') THEN 'no_dx'
  WHEN Other_Diagnosis REGEXP 'CHEST PAIN|PALPIT|DIZZ|LIGHTHEAD|VERTIGO|DEHYDRAT|HEAT EXHAUST|HEAT STROKE|SHORTNESS|SOB|DYSPNEA|CARDIAC|TACHYCARD|FIBRILLATION|ASTHMA|SYNCOPE|SEIZURE|FAINT'
       THEN 'medical_event'
  WHEN Other_Diagnosis REGEXP 'RHABDO' THEN 'rhabdomyolysis'
  WHEN Other_Diagnosis REGEXP 'PAIN|INJURY|TENDON|TENDIN|BURSITIS|SPASM|SWELLING|EFFUSION|TORTICOLLIS|COSTOCHONDRITIS|SORE|STRAIN|SPRAIN'
       THEN 'pain_or_injury'
  ELSE 'other'
END;
SET SQL_SAFE_UPDATES = 1;

-- ---------------------------------------------------------------------
-- STEP 6: Scope. Core = weight lifting or exercise equipment (a gym
-- owner's world). General exercise (walking/running) is set aside.
-- Cases are one row each with activity flags, so nothing is double counted
-- (about 2% of cases touch more than one activity category).
-- ---------------------------------------------------------------------
ALTER TABLE neiss_fitness ADD COLUMN scope VARCHAR(20);

SET SQL_SAFE_UPDATES = 0;
UPDATE neiss_fitness
SET scope = CASE
  WHEN is_weightlifting OR is_equipment THEN 'core_gym'
  WHEN is_martial_arts OR is_boxing     THEN 'combat'
  ELSE 'general_exercise'
END;
SET SQL_SAFE_UPDATES = 1;

-- Expect core_gym = 25,085
SELECT scope, COUNT(*) FROM neiss_fitness GROUP BY scope;

-- ---------------------------------------------------------------------
-- STEP 7: "How it happened" categories, from the narrative text.
-- Keyword rules in priority order, a second pass over the leftovers,
-- one false-match fix, and rhabdomyolysis split out of strain.
-- ---------------------------------------------------------------------
ALTER TABLE neiss_fitness ADD COLUMN mechanism VARCHAR(30);

SET SQL_SAFE_UPDATES = 0;

-- Pass 1
UPDATE neiss_fitness
SET mechanism = CASE
  WHEN dx_group = 'medical_event' THEN 'medical_event'
  WHEN narrative REGEXP 'DROPP|WEIGHT (FELL|ROLL|LAND)|(FELL|ROLLED|LANDED) (ONTO|ON TOP)|PINNED|CRUSH'
       THEN 'dropped_or_struck_by_weight'
  WHEN narrative REGEXP 'FELL|FALL|TRIP|SLIP|LOST (HIS|HER) (BALANCE|FOOTING)|FLIPPED'
       THEN 'fall_or_trip'
  WHEN narrative REGEXP 'LACERAT|CUT |BURN|PINCH|CAUGHT|SHARP|BUMPED|BELT'
       THEN 'contact_with_equipment'
  WHEN dx_group = 'rhabdomyolysis'
    OR narrative REGEXP 'LIFT|SQUAT|BENCH|CURL|PRESS|WORKOUT|WORKING OUT|EXERCIS|PULL|STRAIN|SPRAIN|OVEREXERT|POP|WEIGHTS'
       THEN 'overexertion_strain'
  ELSE 'unclear'
END;

-- Pass 2: only touches rows still marked unclear
UPDATE neiss_fitness
SET mechanism = CASE
  WHEN narrative REGEXP 'PASSED OUT|SYNCOPE|SEIZURE|FAINT|COLLAPS|UNCONSCIOUS|CHEST PAIN|PALPITAT|DIZZ|LIGHTHEAD|SHORT OF BREATH|WEAKNESS|NUMB|TINGLING'
       THEN 'medical_event'
  WHEN narrative REGEXP '(BAR ?BELL|DUMB ?BELL|DUMBELL|WEIGHT|PLATE|KETTLEBELL).*(HIT|STRUCK)|(HIT|STRUCK).*(BAR ?BELL|DUMB ?BELL|DUMBELL|WEIGHT|PLATE|KETTLEBELL)'
       THEN 'dropped_or_struck_by_weight'
  WHEN narrative REGEXP 'HIT |STRUCK|STUCK|KICKED|STUBBED|MALFUNCTION|SMASHED|BANGED|HITTING'
       THEN 'contact_with_equipment'
  WHEN narrative REGEXP 'TREADMILL|RUNNING|SPRINT|WALKING|BIKE|ROWING|ELLIPTICAL|BACK PAIN|LEG PAIN|CRAMP'
       THEN 'overexertion_strain'
  ELSE 'unclear'
END
WHERE mechanism = 'unclear';

-- Fix a known false match ("dropped to his knees" is a collapse, not a dropped weight)
UPDATE neiss_fitness
SET mechanism = 'medical_event'
WHERE mechanism = 'dropped_or_struck_by_weight'
  AND narrative REGEXP 'DROPPED TO (HIS|HER|THE) (KNEES|FLOOR|GROUND)';

-- Rhabdomyolysis gets its own category (about 65% of cases end in serious outcomes)
UPDATE neiss_fitness
SET mechanism = 'rhabdomyolysis'
WHERE dx_group = 'rhabdomyolysis' AND scope = 'core_gym';

SET SQL_SAFE_UPDATES = 1;

-- ---------------------------------------------------------------------
-- STEP 8: Lookup tables (from the CPSC NEISS coding manual) and the view
-- ---------------------------------------------------------------------
CREATE TABLE lk_body_part (code VARCHAR(5) PRIMARY KEY, body_part VARCHAR(60));
INSERT INTO lk_body_part VALUES
('0','Internal'),('30','Shoulder'),('31','Upper back / chest / ribs'),('32','Elbow'),
('33','Lower arm'),('34','Wrist'),('35','Knee'),('36','Lower leg'),('37','Ankle'),
('38','Pubic region'),('75','Head'),('76','Face'),('77','Eyeball'),
('79','Lower back / lower trunk'),('80','Upper arm'),('81','Upper leg'),('82','Hand'),
('83','Foot'),('84','25-50% of body'),('85','All parts of body'),('87','Not recorded'),
('88','Mouth'),('89','Neck'),('92','Finger'),('93','Toe'),('94','Ear');

CREATE TABLE lk_diagnosis (code VARCHAR(5) PRIMARY KEY, diagnosis VARCHAR(60));
INSERT INTO lk_diagnosis VALUES
('41','Ingested foreign object'),('42','Aspirated foreign object'),('46','Burn, electrical'),
('47','Burn, not specified'),('48','Burn, scald'),('49','Burn, chemical'),('50','Amputation'),
('51','Burn, thermal'),('52','Concussion'),('53','Contusion/abrasion'),('54','Crushing'),
('55','Dislocation'),('56','Foreign body'),('57','Fracture'),('58','Hematoma'),
('59','Laceration'),('60','Dental injury'),('61','Nerve damage'),('62','Internal organ injury'),
('63','Puncture'),('64','Strain or sprain'),('65','Anoxia'),('66','Hemorrhage'),
('67','Electric shock'),('68','Poisoning'),('69','Submersion'),('71','Other/not stated'),
('72','Avulsion'),('73','Burn, radiation'),('74','Dermatitis/conjunctivitis');

CREATE TABLE lk_location (code VARCHAR(5) PRIMARY KEY, location VARCHAR(60));
INSERT INTO lk_location VALUES
('0','Unknown/not recorded'),('1','Home'),('2','Farm/ranch'),('4','Street or highway'),
('5','Other public property'),('6','Mobile home'),('7','Industrial place'),('8','School'),
('9','Place of recreation or sports');

CREATE TABLE lk_disposition (code VARCHAR(5) PRIMARY KEY, disposition VARCHAR(80));
INSERT INTO lk_disposition VALUES
('1','Treated and released'),('2','Treated and transferred'),('4','Treated and admitted'),
('5','Held for observation'),('6','Left without being seen'),('8','Fatality'),('9','Not recorded');

-- View that Power BI (or the exported CSV) reads from.
-- "Serious" = transferred to another hospital, admitted, or fatal.
CREATE OR REPLACE VIEW v_core_gym AS
SELECT
  f.case_number,
  f.treatment_date,
  f.yr,
  CASE WHEN f.sex = 1 THEN 'Male' WHEN f.sex = 2 THEN 'Female'
       WHEN f.sex = 3 THEN 'Non-binary/other' ELSE 'Unknown' END AS sex,
  CASE WHEN f.age = 0 THEN 'Unknown'
       WHEN f.age >= 200 OR f.age < 13 THEN 'Under 13'
       WHEN f.age < 18 THEN '13-17'
       WHEN f.age < 30 THEN '18-29'
       WHEN f.age < 50 THEN '30-49'
       WHEN f.age < 65 THEN '50-64'
       ELSE '65+' END AS age_band,
  CASE WHEN f.age = 0 THEN 7
       WHEN f.age >= 200 OR f.age < 13 THEN 1
       WHEN f.age < 18 THEN 2
       WHEN f.age < 30 THEN 3
       WHEN f.age < 50 THEN 4
       WHEN f.age < 65 THEN 5
       ELSE 6 END AS age_band_order,
  b.body_part AS body_part,
  d.diagnosis AS diagnosis,
  CASE f.mechanism
    WHEN 'overexertion_strain' THEN 'Strain, overuse or pain'
    WHEN 'fall_or_trip' THEN 'Fall or trip'
    WHEN 'dropped_or_struck_by_weight' THEN 'Dropped or struck by weight'
    WHEN 'contact_with_equipment' THEN 'Contact with equipment'
    WHEN 'medical_event' THEN 'Medical event'
    WHEN 'rhabdomyolysis' THEN 'Rhabdomyolysis'
    ELSE 'Unclear' END AS how_it_happened,
  l.location AS location_detail,
  CASE WHEN f.Location = '9' THEN 'Facility' WHEN f.Location = '1' THEN 'Home'
       WHEN f.Location = '0' THEN 'Unknown' ELSE 'Other' END AS venue,
  p.disposition AS outcome,
  CASE WHEN f.Disposition IN ('2','4','8') THEN 1 ELSE 0 END AS is_serious,
  f.weight AS weight,
  CASE WHEN f.Disposition IN ('2','4','8') THEN f.weight ELSE 0 END AS serious_weight,
  f.narrative AS narrative
FROM neiss_fitness f
LEFT JOIN lk_body_part   b ON f.Body_Part   = b.code
LEFT JOIN lk_diagnosis   d ON f.Diagnosis   = d.code
LEFT JOIN lk_location    l ON f.Location    = l.code
LEFT JOIN lk_disposition p ON f.Disposition = p.code
WHERE f.scope = 'core_gym';

-- ---------------------------------------------------------------------
-- STEP 9: Final checks
-- National estimates = SUM(weight). Never report raw row counts as national figures.
-- ---------------------------------------------------------------------
SELECT COUNT(*) AS sample_cases,
       ROUND(SUM(weight)) AS national_est,
       SUM(is_serious) AS serious_sample_cases
FROM v_core_gym;   -- expect 25085 | 972776 | 1496

SELECT how_it_happened, COUNT(*) AS sample_cases
FROM v_core_gym GROUP BY how_it_happened ORDER BY sample_cases DESC;

-- Export for Power BI (turn off "Limit to 1000 rows" first), narrative column omitted:
-- SELECT case_number, treatment_date, yr, sex, age_band, age_band_order, body_part, diagnosis,
--        how_it_happened, location_detail, venue, outcome, is_serious, weight, serious_weight
-- FROM v_core_gym;
