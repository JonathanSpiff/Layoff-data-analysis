-- View the completely cleaned staging dataset to begin exploratory data analysis (EDA).
SELECT *
FROM layoffs_staging2;


-- Find the highest single layoff number and highest layoff percentage in the dataset to look at the extremes.
SELECT MAX(total_laid_off ), MAX(percentage_laid_off )
FROM layoffs_staging2;


-- Filter for companies that laid off 100% of their staff (percentage = 1) 
-- and sort them by funds raised to see which massive companies went completely under.
SELECT *
FROM layoffs_staging2
WHERE percentage_laid_off = 1
ORDER BY funds_raised_millions  DESC;


-- Calculate the grand total of layoffs per company across the entire dataset, sorted from highest to lowest.
SELECT company, SUM(total_laid_off )
FROM layoffs_staging2
GROUP BY company
ORDER BY 2 DESC;


-- Check the full date range of the dataset to find the start and end dates of the recorded layoffs.
SELECT MIN(`date`), MAX(`date`)
FROM layoffs_staging2


-- Aggregate and calculate the total number of layoffs by country to see which nations were hit hardest.
SELECT country, SUM(total_laid_off )
FROM layoffs_staging2
GROUP BY country
ORDER BY 2 DESC;


-- Quick query to view the dataset again for contextual reference during analysis.
SELECT *
FROM layoffs_staging2;


-- Group layoffs by year to identify yearly trends and see which calendar year had the highest total job losses.
SELECT YEAR(`date`), SUM(total_laid_off )
FROM layoffs_staging2
GROUP BY YEAR(`date`)
ORDER BY 1 DESC;


-- Group layoffs by funding stage (e.g., Series B, Post-IPO) to determine which company life-cycles were most vulnerable.
SELECT stage, SUM(total_laid_off )
FROM layoffs_staging2
GROUP BY stage
ORDER BY 2 DESC;


-- Group layoffs by funding stage (duplicate check/query from the previous section).
SELECT stage, SUM(total_laid_off )
FROM layoffs_staging2
GROUP BY stage
ORDER BY 2 DESC;


-- Calculate the average percentage of staff laid off by each company to see the relative scale of the impact on workforces.
SELECT company, AVG(percentage_laid_off)
FROM layoffs_staging2
GROUP BY company
ORDER BY 2 DESC;


-- Extract the year and month (YYYY-MM) from the date to calculate total layoffs on a month-by-month basis over time.
SELECT SUBSTRING(`date`,1,7) AS MONTH, SUM(total_laid_off)
FROM layoffs_staging2
WHERE SUBSTRING(`date`,1,7) IS NOT NULL
GROUP BY MONTH
ORDER BY 1 ASC


-- Use a CTE and a window function to calculate a month-by-month running/rolling total of layoffs across the entire timeline.
WITH Rolling_Total AS 
(SELECT SUBSTRING(`date`,1,7) AS MONTH, SUM(total_laid_off) AS total_off
FROM layoffs_staging2
WHERE SUBSTRING(`date`,1,7) IS NOT NULL
GROUP BY MONTH
ORDER BY 1 ASC
)
SELECT MONTH,total_off
,SUM(total_off) OVER(ORDER BY MONTH) AS rolling_total
FROM Rolling_Total;


-- Break down the total layoffs by both company and specific date, ordered chronologically.
SELECT company,date, SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company, date
ORDER BY 2 DESC;


-- Calculate the total layoffs for each individual company broken down by year.
SELECT company,YEAR(date), SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company, YEAR(date)
ORDER BY 3 DESC


-- Use multiple CTEs and a DENSE_RANK() window function to identify, rank, 
-- and filter the top 5 companies with the most layoffs for each individual calendar year.
WITH Company_Year (company,years,total_laid_off) AS 
(
SELECT company,YEAR(date), SUM(total_laid_off)
FROM layoffs_staging2
GROUP BY company, YEAR(date)
), Company_Year_Rank AS
(SELECT *, DENSE_RANK() OVER (PARTITION BY years ORDER BY total_laid_off DESC) AS Ranking
FROM Company_Year 
WHERE years IS NOT NULL
)
SELECT*
FROM Company_year_Rank
WHERE Ranking <= 5