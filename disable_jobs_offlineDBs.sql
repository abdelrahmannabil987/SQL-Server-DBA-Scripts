/*******************************************************************************
 Script      : disable_jobs_offlineDBs
 Purpose     : Find SQL Agent jobs that still point to databases that are
               OFFLINE and disable them, so they stop failing and stop
               sending false failure alerts.
 Scope       : msdb (SQL Server Agent jobs).
 Requirements: sysadmin, or SQLAgentOperatorRole / job owner rights.
 Structure   : The script has 3 independent sections (separated by GO):
   Section 1 - Match by the job step's DATABASE context (database_name).
               Has a @Execute switch: 0 = preview only, 1 = disable.
   Section 2 - Preview only: match by database NAME found in the step's
               COMMAND text (catches jobs that run in master/msdb but use
               the offline DB inside the command, e.g. backup jobs).
   Section 3 - Disable the jobs found by Section 2 (command-text match).
 Notes       :
   - Disabling a job is reversible: sp_update_job @enabled = 1.
   - Section 3 has no preview switch - always run Section 2 first and
     review the list before running Section 3.
   - The LIKE '%name%' match in Sections 2/3 can give false positives:
     e.g. an offline DB named "HR" also matches a command that uses
     "HR_Archive". Review the preview list carefully.
   - Save the list of disabled jobs so you can re-enable them when the
     database comes back ONLINE.
*******************************************************************************/

USE msdb;
GO

/*==============================================================================
 SECTION 1: Jobs whose step runs in the context of an OFFLINE database
==============================================================================*/
DECLARE @Execute bit = 1;   -- 0 = preview only | 1 = preview and disable

-- Temp list of the target jobs
DECLARE @jobs TABLE (job_id uniqueidentifier, job_name sysname, db_name sysname);

INSERT INTO @jobs (job_id, job_name, db_name)
SELECT DISTINCT j.job_id, j.name, s.database_name
FROM msdb.dbo.sysjobs j
JOIN msdb.dbo.sysjobsteps s ON s.job_id = j.job_id          -- steps of each job
JOIN sys.databases d        ON d.name = s.database_name      -- step's database context
WHERE d.state_desc = 'OFFLINE'                               -- database is offline
  AND j.enabled = 1;                                         -- only jobs that are still enabled

-- Show the jobs that will be affected
SELECT job_name, db_name FROM @jobs ORDER BY job_name;

IF @Execute = 1
BEGIN
    DECLARE @job_id uniqueidentifier, @job_name sysname;

    -- Loop over each job and disable it
    DECLARE c CURSOR LOCAL FAST_FORWARD FOR
        SELECT DISTINCT job_id, job_name FROM @jobs;
    OPEN c;
    FETCH NEXT FROM c INTO @job_id, @job_name;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        EXEC msdb.dbo.sp_update_job @job_id = @job_id, @enabled = 0;   -- disable the job
        PRINT 'Disabled: ' + @job_name;
        FETCH NEXT FROM c INTO @job_id, @job_name;
    END
    CLOSE c; DEALLOCATE c;
END
GO

/*==============================================================================
 SECTION 2: PREVIEW - jobs that mention an OFFLINE database in the step COMMAND
            (read only)
==============================================================================*/
SELECT DISTINCT j.name AS job_name, d.name AS offline_db
FROM msdb.dbo.sysjobs j
JOIN msdb.dbo.sysjobsteps s ON s.job_id = j.job_id
JOIN sys.databases d ON s.command LIKE '%' + d.name + '%'    -- DB name appears in the command text
WHERE d.state_desc = 'OFFLINE' AND j.enabled = 1;
GO

/*==============================================================================
 SECTION 3: DISABLE - the jobs returned by Section 2
            WARNING: no preview switch here - review Section 2 output first.
==============================================================================*/
DECLARE @job_name sysname;

DECLARE c CURSOR LOCAL FAST_FORWARD FOR
    SELECT DISTINCT j.name
    FROM msdb.dbo.sysjobs j
    JOIN msdb.dbo.sysjobsteps s ON s.job_id = j.job_id
    JOIN sys.databases d ON s.command LIKE '%' + d.name + '%'
    WHERE d.state_desc = 'OFFLINE' AND j.enabled = 1;

OPEN c;
FETCH NEXT FROM c INTO @job_name;
WHILE @@FETCH_STATUS = 0
BEGIN
    EXEC msdb.dbo.sp_update_job @job_name = @job_name, @enabled = 0;   -- disable the job
    PRINT 'Disabled: ' + @job_name;
    FETCH NEXT FROM c INTO @job_name;
END
CLOSE c; DEALLOCATE c;
GO
