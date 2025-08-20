-- not up to date (only till 2021) try doing this with more recent COVID data

-- remove duplicate
ALTER TABLE COVIDDATABASE..CovidDeaths
DROP COLUMN total_cases

-- add total cases
ALTER TABLE COVIDDATABASE..CovidDeaths
ADD [total_cases] AS ((total_cases_per_million/1000000) * population) PERSISTED


-- Looking at Total Cases vs Total Ceaths
-- Shows the likelihood of death when COVID is contracted
-- It's important to include "WHERE continent is not null" since data that has continent value as null places the
-- continent in the country column instead which is detrimental when working with country data


-- WORKING WITH COUNTRY DATA

SELECT Location, date, total_cases, total_deaths, (total_deaths/total_cases)*100 as DeathPercentage
FROM COVIDDATABASE..CovidDeaths
WHERE continent is not null
ORDER BY 1,2

-- Looking at Total Cases vs Population
-- Shows the percentage of population that contracted COVID
SELECT Location, date, total_cases, population, (total_cases/population)*100 as PercentPopulationInfected
FROM COVIDDATABASE..CovidDeaths
WHERE continent is not null
ORDER BY 1,2

-- Countries with highest infection rate compared to Population
SELECT Location, population, MAX(total_cases) as HighestInfectionCount, MAX((total_cases/population))*100 as PercentPopulationInfected
FROM COVIDDATABASE..CovidDeaths
WHERE continent is not null
Group by Location, Population
ORDER BY PercentPopulationInfected desc

-- Countries with the Highest Death Count per Population
SELECT Location, MAX(CAST(total_deaths as INT)) as TotalDeathCount
FROM COVIDDATABASE..CovidDeaths
WHERE continent is not null
Group by Location
ORDER BY TotalDeathCount desc

-- WORKING WITH CONTINENT DATA

-- this actually gives the correct world/continent data for some reason because the correct continent data was
-- counted in country column for some reason

--SELECT location, MAX(CAST(total_deaths as INT)) as TotalDeathCount
--FROM COVIDDATABASE..CovidDeaths
--WHERE continent is null
--Group by location
--ORDER BY TotalDeathCount desc

-- Continents with the Highest Death Count per Population
SELECT Location, MAX(CAST(total_deaths as INT)) as TotalDeathCount
FROM COVIDDATABASE..CovidDeaths
WHERE continent is not null
Group by Location
ORDER BY TotalDeathCount desc

--WORKING WITH GLOBAL DATA

-- World Death Percentage
SELECT SUM(new_cases) as total_cases_world, SUM(new_deaths) as total_deaths_world, SUM(cast(new_deaths as float))/SUM(cast(new_cases as float))*100 as WorldDeathPercentage
FROM COVIDDATABASE..CovidDeaths
WHERE continent is not null
ORDER BY 1,2

-- World Death Percentage by Date
SELECT date, SUM(new_cases) as total_cases_world, SUM(new_deaths) as total_deaths_world, SUM(cast(new_deaths as float))/SUM(cast(new_cases as float))*100 as WorldDeathPercentage
FROM COVIDDATABASE..CovidDeaths
WHERE continent is not null
Group by date
ORDER BY 1,2

-- WORKING WITH BOTH TABLES

--Looking at Total Population vs Vaccinations
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
 SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.location order by dea.location, dea.Date)
 as RollingVaccinationCount
From COVIDDATABASE..CovidDeaths dea
Join COVIDDATABASE..CovidVaccines vac
	On dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null
order by 2,3

-- Use CTE
With PopvsVac (Continent, Location, Date, Population, New_Vaccinations, RollingVaccinationCount)
as(
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
 SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.location order by dea.location, dea.Date)
 as RollingVaccinationCount
From COVIDDATABASE..CovidDeaths dea
Join COVIDDATABASE..CovidVaccines vac
	On dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null
--order by 2,3
)
Select *, (CONVERT(float, RollingVaccinationCount)/Population) * 100
from PopvsVac
order by 2,3

-- Use Temp Table
DROP table if exists #PercentPopulationVaccinated
Create Table #PercentPopulationVaccinated
(
Continent nvarchar(255),
Location nvarchar(255),
Date datetime,
Population numeric,
New_Vaccinations numeric,
RollingVaccinationCount numeric
)

Insert into #PercentPopulationVaccinated
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
 SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.location order by dea.location, dea.Date)
 as RollingVaccinationCount
From COVIDDATABASE..CovidDeaths dea
Join COVIDDATABASE..CovidVaccines vac
	On dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null

Select *, (CONVERT(float, RollingVaccinationCount)/Population) * 100
from #PercentPopulationVaccinated
order by 2,3


-- Views
-- Need the GO statements to place the CREATE VIEW query in its own separate batch

IF OBJECT_ID('dbo.PercentPopulationVaccinated', 'V') IS NOT NULL
	DROP VIEW dbo.PercentPopulationVaccinated
GO
Create View PercentPopulationVaccinated as 
Select dea.continent, dea.location, dea.date, dea.population, vac.new_vaccinations,
 SUM(CONVERT(int, vac.new_vaccinations)) OVER (Partition by dea.location order by dea.location, dea.Date)
 as RollingVaccinationCount
From COVIDDATABASE..CovidDeaths dea
Join COVIDDATABASE..CovidVaccines vac
	On dea.location = vac.location
	and dea.date = vac.date
where dea.continent is not null
GO

Select *
From PercentPopulationVaccinated
order by 2,3