USE project;
SET SQL_SAFE_UPDATES = 0;

-- 0. BACKUP
CREATE TABLE hr_backup AS SELECT * FROM hr;

-- 1. Merapikan kolom id dan menjadikanya primary key
ALTER TABLE hr CHANGE COLUMN `ï»¿id` id VARCHAR(20) NOT NULL;
ALTER TABLE hr ADD PRIMARY KEY (id);

select * from hr;

-- 2. Hapus spasi berlebih pada nama
UPDATE hr
SET first_name = TRIM(first_name),
    last_name  = TRIM(last_name);

select * from hr;

-- 3. Menyamakan format tanggal lahir & tanggal masuk menjadi YYYY-MM-DD
UPDATE hr
SET birthdate = DATE_FORMAT(
        CASE WHEN birthdate LIKE '%/%'
             THEN STR_TO_DATE(birthdate, '%m/%d/%Y')
             ELSE STR_TO_DATE(birthdate, '%m-%d-%y') END, '%Y-%m-%d'),
    hire_date = DATE_FORMAT(
        CASE WHEN hire_date LIKE '%/%'
             THEN STR_TO_DATE(hire_date, '%m/%d/%Y')
             ELSE STR_TO_DATE(hire_date, '%m-%d-%y') END, '%Y-%m-%d');
	
    select * from hr;

-- 4. termdate: kosong jadi NULL, buang jam dan tulisan UTC
UPDATE hr SET termdate = NULL WHERE termdate = '';
UPDATE hr
SET termdate = DATE_FORMAT(STR_TO_DATE(LEFT(termdate, 19), '%Y-%m-%d %H:%i:%s'), '%Y-%m-%d')
WHERE termdate IS NOT NULL;

select * from hr;

-- 5. Mengubahbah tipe kolom dari TEXT menjadi DATE
ALTER TABLE hr
    MODIFY birthdate DATE,
    MODIFY hire_date DATE,
    MODIFY termdate  DATE;


-- 6. Koreksi abad: tahun lahir "66" yang terbaca 2066 dimundurkan menjadi 1966
UPDATE hr
SET birthdate = DATE_SUB(birthdate, INTERVAL 100 YEAR)
WHERE birthdate > CURDATE();

-- 7. Menambah kolom untuk mengabungkan nama
ALTER TABLE hr ADD COLUMN full_name VARCHAR(100) AFTER id;

-- 8. Isi dengan gabungan nama depan + nama belakang
UPDATE hr
SET full_name = CONCAT_WS(' ', TRIM(first_name), TRIM(last_name));

-- 9. mengabungkan kolom nama menjadi satu
alter table hr 
drop column first_name,
drop column last_name;

-- 10. menambahkan kolom age
alter table hr add column age INT;
update hr set age = timestampdiff(year,birthdate,curdate());

-- 11. menambahkan kolom status, age_calc, age_group, tenure_years, tenure_band, status_detail, job_level, flag_hireud_nder18
ALTER TABLE hr
ADD COLUMN status VARCHAR(20),
ADD COLUMN age_calc INT,
ADD COLUMN age_group VARCHAR(20),
ADD COLUMN tenure_years DECIMAL(4,1),
ADD COLUMN tenure_band VARCHAR(20),
ADD COLUMN status_detail VARCHAR(30),
ADD COLUMN job_level VARCHAR(30),
ADD COLUMN flag_hired_under18 TINYINT(1);

-- 12. Isi age_calc dan age_group (menggunakan patokan tahun 2026 sesuai file hr_clean)
UPDATE hr
SET age_calc = TIMESTAMPDIFF(YEAR, birthdate, '2026-12-17');

UPDATE hr
SET age_group = CASE
    WHEN age_calc < 25 THEN '<25'
    WHEN age_calc BETWEEN 25 AND 34 THEN '25-34'
    WHEN age_calc BETWEEN 35 AND 44 THEN '35-44'
    WHEN age_calc BETWEEN 45 AND 54 THEN '45-54'
    ELSE '55+'
END;

-- 13. Isi status dan status_detail
UPDATE hr
SET status = CASE
    WHEN termdate IS NULL OR termdate > '2026-12-17' THEN 'Active'
    ELSE 'Resigned'
END;

UPDATE hr
SET status_detail = CASE
    WHEN termdate IS NULL THEN 'Active'
    WHEN termdate > '2026-12-17' THEN 'Scheduled Departure'
    ELSE 'Resigned'
END;

-- 14. Isi tenure_years dan tenure_band
UPDATE hr
SET tenure_years = ROUND(
    DATEDIFF(
        IF(termdate IS NOT NULL AND termdate <= '2026-12-17', termdate, '2026-12-17'), 
        hire_date
    ) / 365.25, 1
);

UPDATE hr
SET tenure_band = CASE
    WHEN tenure_years < 2 THEN '<2 yrs'
    WHEN tenure_years < 5 THEN '2-4 yrs'
    WHEN tenure_years < 10 THEN '5-9 yrs'
    WHEN tenure_years < 15 THEN '10-14 yrs'
    ELSE '15+ yrs'
END;

-- 15. Isi job_level dan flag_hired_under18
UPDATE hr
SET job_level = CASE
    WHEN jobtitle LIKE '%Manager%' OR jobtitle LIKE '%Director%' OR jobtitle LIKE '%VP%' THEN 'Leadership/Manager'
    ELSE 'Non-Manager'
END;

UPDATE hr
SET flag_hired_under18 = IF(TIMESTAMPDIFF(YEAR, birthdate, hire_date) < 18, 1, 0);

SET SQL_SAFE_UPDATES = 1;


select * from hr;
