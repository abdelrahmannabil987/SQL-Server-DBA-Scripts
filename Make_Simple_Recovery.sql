/*******************************************************************************
 Script      : Make_Simple_Recovery
 Purpose     : Switch the DB_Audit_Collection database to SIMPLE recovery
               model and shrink its transaction log file to ~1 GB, to stop
               the log from growing and free disk space.
 Scope       : One database: DB_Audit_Collection.
 Requirements: ALTER permission on the database (db_owner or sysadmin).
 Structure   :
   STEP 1 - Check: current recovery model, why the log can't be reused
            (log_reuse_wait_desc), and current log file size.
   STEP 2 - Change recovery to SIMPLE, CHECKPOINT, then shrink the log.
   STEP 3 - Verify: new log size and recovery model.
 Notes       :
   - SIMPLE recovery means NO transaction log backups and NO point-in-time
     restore. Recovery is only possible to the last FULL/DIFF backup.
     Use only for databases where that is acceptable (e.g. monitoring /
     audit collection data).
   - Switching to SIMPLE breaks the log backup chain. Disable any log
     backup job for this database, or it will fail.
   - Not allowed if the database is in an Availability Group or
     mirroring - remove it first.
   - If log_reuse_wait_desc shows something other than NOTHING /
     CHECKPOINT (e.g. ACTIVE_TRANSACTION, REPLICATION), the shrink may not
     reduce the file until that is resolved.
   - 1024 in SHRINKFILE = target size in MB. Do not shrink lower than the
     log really needs, or it will just grow again.
   - size column is in 8 KB pages, so size*8/1024 = MB.
*******************************************************************************/

/*------------------------------------------------------------------------------
 STEP 1: Check current state (read only)
------------------------------------------------------------------------------*/
SELECT d.name, d.recovery_model_desc, d.log_reuse_wait_desc,
       mf.name AS log_logical_name, mf.size*8/1024 AS log_size_mb
FROM sys.databases d
JOIN sys.master_files mf ON mf.database_id = d.database_id AND mf.type_desc = 'LOG'
WHERE d.name = 'DB_Audit_Collection';


/*------------------------------------------------------------------------------
 STEP 2: Switch to SIMPLE and shrink the log
------------------------------------------------------------------------------*/
USE [master];
ALTER DATABASE [DB_Audit_Collection] SET RECOVERY SIMPLE;
GO
USE [DB_Audit_Collection];
CHECKPOINT;                                           -- mark inactive log space as reusable
DBCC SHRINKFILE (N'DB_Audit_Collection_log', 1024);   -- shrink log to 1024 MB (logical file name from STEP 1)
GO

/*------------------------------------------------------------------------------
 STEP 3: Verify the result
------------------------------------------------------------------------------*/
SELECT name, size*8/1024 AS size_mb FROM sys.database_files WHERE type_desc = 'LOG';
SELECT recovery_model_desc FROM sys.databases WHERE name = 'DB_Audit_Collection';
