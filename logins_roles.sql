/*******************************************************************************
 Script      : logins_roles
 Purpose     : Give two Windows (domain) accounts access to a database:
                 1. Create the server LOGIN (if it does not exist).
                 2. Create the database USER mapped to it (if it does not exist).
                 3. Add the user to roles:
                      db_datareader - read all tables/views
                      db_datawriter - insert/update/delete in all tables
                      db_executor   - execute all procedures/functions
                                      (custom role, created if missing)
                      db_ddladmin   - create/alter/drop objects (DDL)
 Scope       : Server (logins) + ONE target database (users and roles).
 Requirements: securityadmin (or sysadmin) for logins, and db_owner /
               db_securityadmin in the target database.
 Notes       :
   - IMPORTANT: database users and roles are created in the database set
     by USE. Change "USE master" (second USE below) to the target
     application database before running. Leaving it as master gives these
     accounts write/DDL rights in master.
   - The script is re-runnable: IF ... IS NULL checks skip existing
     logins/users/roles, and adding a member that already exists is ignored.
   - db_ddladmin is a powerful role (can drop/alter tables). Grant it only
     if the users really need to change the schema.
   - To give access to another database, run the database part again with
     a different USE.
*******************************************************************************/

/*------------------------------------------------------------------------------
 STEP 1: Server-level logins (from Windows / Active Directory)
------------------------------------------------------------------------------*/
USE master;
IF SUSER_ID('ANDALUSIA\omar.amir') IS NULL
    CREATE LOGIN [ANDALUSIA\omar.amir] FROM WINDOWS;
IF SUSER_ID('ANDALUSIA\Abdelrahman-hassan') IS NULL
    CREATE LOGIN [ANDALUSIA\Abdelrahman-hassan] FROM WINDOWS;

/*------------------------------------------------------------------------------
 STEP 2: Database users mapped to the logins
         >>> Change this to the target database: USE [YourDatabase];
------------------------------------------------------------------------------*/
-- USE [YourDatabase];
IF USER_ID('ANDALUSIA\omar.amir') IS NULL
    CREATE USER [ANDALUSIA\omar.amir] FOR LOGIN [ANDALUSIA\omar.amir];
IF USER_ID('ANDALUSIA\Abdelrahman-hassan') IS NULL
    CREATE USER [ANDALUSIA\Abdelrahman-hassan] FOR LOGIN [ANDALUSIA\Abdelrahman-hassan];

/*------------------------------------------------------------------------------
 STEP 3: Read / write permissions on all tables
------------------------------------------------------------------------------*/
ALTER ROLE db_datareader ADD MEMBER [ANDALUSIA\omar.amir];
ALTER ROLE db_datawriter ADD MEMBER [ANDALUSIA\omar.amir];
ALTER ROLE db_datareader ADD MEMBER [ANDALUSIA\Abdelrahman-hassan];
ALTER ROLE db_datawriter ADD MEMBER [ANDALUSIA\Abdelrahman-hassan];


/*------------------------------------------------------------------------------
 STEP 4: Custom role to EXECUTE all stored procedures and functions
         (SQL Server has no built-in role for this)
------------------------------------------------------------------------------*/
IF DATABASE_PRINCIPAL_ID('db_executor') IS NULL
BEGIN
    CREATE ROLE db_executor;
    GRANT EXECUTE TO db_executor;   -- all procedures and functions in this DB
END

ALTER ROLE db_executor ADD MEMBER [ANDALUSIA\omar.amir];
ALTER ROLE db_executor ADD MEMBER [ANDALUSIA\Abdelrahman-hassan];

/*------------------------------------------------------------------------------
 STEP 5: DDL rights (create / alter / drop objects) - use with care
------------------------------------------------------------------------------*/
ALTER ROLE db_ddladmin ADD MEMBER [ANDALUSIA\Abdelrahman-hassan];
ALTER ROLE db_ddladmin ADD MEMBER [ANDALUSIA\omar.amir];
