-- View the initial raw dataset to understand its structure and contents.
SELECT *
FROM layoffs; 


-- Create a staging table with the exact same columns as the raw data. 
-- This ensures the original data is preserved while we clean the staging copy.
CREATE TABLE layoffs_staging
LIKE layoffs;


-- Populate the new staging table with all records from the original table.
INSERT layoffs_staging
SELECT *
FROM layoffs;


-- Assign a row number to identify potential duplicates. 
-- Rows with identical data across these specific columns will receive a row number > 1.
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company, industry,total_laid_off, percentage_laid_off, 'date') AS row_num
FROM layoffs_staging;


-- Use a Common Table Expression (CTE) to filter and display the duplicate rows 
-- (where row_num is greater than 1) based on all relevant columns.
WITH duplicate_cte AS
( 
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company,location, industry,total_laid_off, percentage_laid_off, 'date', stage, country, funds_raised_millions) AS row_num
FROM layoffs_staging
)
SELECT *
FROM duplicate_cte
WHERE row_num > 1;


-- Verify the duplicates for a specific company (Casper) as an example.
select *
FROM layoffs_staging
WHERE company = 'Casper'


-- Attempt to create a second staging table to handle data type changes 
-- and accommodate a new column for row numbers.
-- world_layoffs.layoffs_staging definition

CREATE TABLE `layoffs_staging2` (
  `company` varchar(50) DEFAULT NULL,
  `location` varchar(50) DEFAULT NULL,
  `industry` varchar(50) DEFAULT NULL,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` varchar(50) DEFAULT NULL,
  `date` varchar(50) DEFAULT NULL,
  `stage` varchar(50) DEFAULT NULL,
  `country` varchar(50) DEFAULT NULL,
  `funds_raised_millions` int DEFAULT NULL
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;


-- Re-create the second staging table using 'text' data types to prevent truncation,
-- and officially include the `row_num` column so duplicates can be easily deleted later.
-- world_layoffs.layoffs_staging definition

CREATE TABLE `layoffs_staging2` (
  `company` text,
  `location` text,
  `industry` text,
  `total_laid_off` int DEFAULT NULL,
  `percentage_laid_off` text,
  `date` text,
  `stage` text,
  `country` text,
  `funds_raised_millions` int DEFAULT NULL,
  `row_num` INT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci;


-- Check for duplicates in the newly created second staging table.
SELECT *
FROM layoffs_staging2
WHERE row_num >1;


-- Insert the data along with calculated row numbers into the new staging table 
-- to isolate duplicate records for deletion.
INSERT INTO layoffs_staging2
SELECT *,
ROW_NUMBER() OVER(
PARTITION BY company,location, industry,total_laid_off, percentage_laid_off, 'date', stage, country, funds_raised_millions) AS row_num
FROM layoffs_staging2


-- Delete the duplicate rows identified by a row number greater than 1.
DELETE 
FROM layoffs_staging2
WHERE row_num >1;


-- Verify the data after duplicate removal.
SELECT *
FROM layoffs_staging2;


-- Preview the `company` column to identify any leading or trailing spaces that need cleaning.
SELECT company, TRIM(company)
FROM layoffs_staging2


-- Remove leading and trailing spaces from the `company` names to standardize them.
UPDATE layoffs_staging2
SET company = TRIM(company);


-- Review unique values in the `industry` column to spot inconsistencies or spelling errors.
SELECT DISTINCT industry
FROM layoffs_staging2
;


-- Standardize the 'Crypto' industry naming by updating all variations 
-- (e.g., Cryptocurrency) to a single, uniform format.
UPDATE layoffs_staging2
SET industry = 'Crypto'
WHERE industry LIKE 'Crypto%';


-- Look for formatting issues or inconsistencies specifically in 'United States' entries.
SELECT *
FROM layoffs_staging2
WHERE country LIKE 'United States%'


-- Preview the `country` column to see the effect of removing trailing punctuation (periods).
SELECT DISTINCT country, TRIM(TRAILING '.' FROM country)
FROM layoffs_staging2
ORDER BY 1;


-- Clean up the `country` column by removing trailing periods.
UPDATE layoffs_staging2
SET country = TRIM(TRAILING '.' FROM country)
WHERE country LIKE 'United States%'


-- Preview the current string format of the dates before attempting to standardize them.
SELECT *
FROM layoffs_staging2;

SELECT `date`
FROM layoffs_staging2;


-- Convert the date strings into a standard SQL Date format (YYYY-MM-DD).
UPDATE layoffs_staging2
SET `date` = STR_TO_DATE(`date`, '%m/%d/%Y')


-- Permanently modify the `date` column's data type from TEXT/VARCHAR to DATE in the table schema.
ALTER TABLE layoffs_staging2
MODIFY COLUMN `date` DATE;


-- Identify records where both key metrics (total laid off and percentage laid off) are missing.
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL
AND percentage_laid_off IS NULL;


-- Find rows with missing or completely blank `industry` values.
SELECT * FROM layoffs_staging2
WHERE industry is NULL
OR industry = ''


-- Investigate a specific company (Bally) as an example to see its missing industry data.
SELECT * FROM layoffs_staging2 
WHERE company LIKE 'Bally%'


-- Perform a self-join to see if missing industry data for a company 
-- can be populated using another existing row for that exact same company.
SELECT t1.industry, t2.industry
FROM layoffs_staging2 AS t1 
JOIN layoffs_staging2 AS t2
	ON t1.company = t2.company 
	AND t1.location = t2.location
WHERE (t1.industry IS NULL OR t1.industry = '')
AND t2.industry IS NOT NULL;


-- Update missing or blank `industry` values by copying them from 
-- other populated rows belonging to the same company.
UPDATE layoffs_staging2 AS t1 
JOIN layoffs_staging2 AS t2
	ON t1.company = t2.company 
SET t1.industry = t2.industry
WHERE (t1.industry IS NULL OR t1.industry = '')
AND t2.industry IS NOT NULL


-- Re-check for rows that are still missing both `total_laid_off` and `percentage_laid_off` data.
SELECT *
FROM layoffs_staging2
WHERE total_laid_off IS NULL 
AND percentage_laid_off IS NULL;


-- Remove rows that lack both `total_laid_off` and `percentage_laid_off` data, 
-- as they hold little analytical value for this specific dataset.
DELETE 
FROM layoffs_staging2
WHERE total_laid_off IS NULL 
AND percentage_laid_off IS NULL;


-- Review the final cleaned dataset and drop the temporary `row_num` column 
-- since it is no longer needed after removing duplicates.
SELECT *
FROM layoffs_staging2; 

ALTER TABLE layoffs_staging2 
DROP COLUMN row_num;