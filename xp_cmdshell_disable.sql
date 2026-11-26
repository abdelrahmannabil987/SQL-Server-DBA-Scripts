/*******************************************************************************
 Script      : xp_cmdshell_disable
 Purpose     : Check the current xp_cmdshell setting, then DISABLE it.
               xp_cmdshell lets T-SQL run Windows commands with the SQL
               Server service account's rights, so it is a security risk and
               should be OFF unless really needed.
 Scope       : Server level.
 Requirements: sysadmin (ALTER SETTINGS).
 Structure   :
   STEP 1 - Check: configured value vs running value (1 = on, 0 = off).
   STEP 2 - Turn on 'show advanced options' (xp_cmdshell is an advanced
            option), disable xp_cmdshell, then hide advanced options again.
 Notes       :
   - Takes effect immediately (RECONFIGURE), no restart needed.
   - CONFLICT: any job or procedure that calls xp_cmdshell will fail after
     this - e.g. Step 2 of [DBA-MonitorCPUAndMemoryJob]. Find them first:
       SELECT j.name, s.step_name FROM msdb.dbo.sysjobs j
       JOIN msdb.dbo.sysjobsteps s ON s.job_id = j.job_id
       WHERE s.command LIKE '%xp_cmdshell%';
   - To enable again: set 'xp_cmdshell' to 1 the same way.
   - Run STEP 1 again afterwards to confirm running_value = 0.
*******************************************************************************/

/*------------------------------------------------------------------------------
 STEP 1: Current setting (read only)
------------------------------------------------------------------------------*/
SELECT name, value AS configured_value, value_in_use AS running_value
FROM sys.configurations
WHERE name = 'xp_cmdshell';


/*------------------------------------------------------------------------------
 STEP 2: Disable xp_cmdshell
------------------------------------------------------------------------------*/
EXEC sp_configure 'show advanced options', 1; RECONFIGURE;   -- show advanced options
EXEC sp_configure 'xp_cmdshell', 0;           RECONFIGURE;   -- disable xp_cmdshell
EXEC sp_configure 'show advanced options', 0; RECONFIGURE;   -- hide advanced options again
