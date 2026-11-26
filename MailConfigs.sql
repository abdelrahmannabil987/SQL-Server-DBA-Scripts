/*******************************************************************************
 Script      : MailConfigs
 Purpose     : Set up Database Mail so SQL Server / SQL Agent can send email
               alerts (job failures, alerts, monitoring scripts):
                 1. Enable the Database Mail feature.
                 2. Create a mail ACCOUNT (SMTP server + sender address).
                 3. Create a mail PROFILE and link the account to it.
                 4. Create an OPERATOR (the alert recipient).
                 5. Tell SQL Agent to use this profile for notifications.
 Scope       : Server level (configuration is stored in msdb).
 Requirements: sysadmin.
 Notes       :
   - Run once per server. Running again fails because the account,
     profile and operator already exist.
   - SQL Server Agent must be RESTARTED after step 5 for the Agent to
     start sending mail.
   - Test after setup:
       EXEC msdb.dbo.sp_send_dbmail @profile_name = N'DBA_Profile',
            @recipients = N'abdelrahman.nabil@andalusiagroup.net',
            @subject = N'Test', @body = N'Database Mail is working.';
   - Check sending status / errors:
       SELECT * FROM msdb.dbo.sysmail_allitems ORDER BY send_request_date DESC;
       SELECT * FROM msdb.dbo.sysmail_event_log ORDER BY log_date DESC;
   - The server's IP must be allowed to relay on the mail server (port 25).
*******************************************************************************/

USE msdb;
GO

-- STEP 1: Enable Database Mail
EXEC sp_configure 'show advanced options', 1; RECONFIGURE;
EXEC sp_configure 'Database Mail XPs', 1;     RECONFIGURE;

-- STEP 2: Mail account. Port 25 with no login: sending to your own domain's
-- mail server is a normal delivery, so no password is needed.
EXEC sysmail_add_account_sp
     @account_name    = N'DBA_Account',
     @email_address   = N'abdelrahman.nabil@andalusiagroup.net',   -- sender address
     @display_name    = N'SQL Server Alerts',                      -- sender name shown in inbox
     @mailserver_name = N'mail.andalusiagroup.net',                -- SMTP server
     @port            = 25,
     @enable_ssl      = 0;

-- STEP 3: Profile linked to the account
EXEC sysmail_add_profile_sp        @profile_name = N'DBA_Profile';
EXEC sysmail_add_profileaccount_sp @profile_name = N'DBA_Profile',
                                   @account_name = N'DBA_Account',
                                   @sequence_number = 1;            -- first account tried

-- STEP 4: Operator (the person who receives alerts)
EXEC sp_add_operator @name = N'DBA',
     @email_address = N'abdelrahman.nabil@andalusiagroup.net';

-- STEP 5: SQL Agent uses this profile (restart SQL Agent afterwards)
EXEC sp_set_sqlagent_properties @use_databasemail = 1,
                                @databasemail_profile = N'DBA_Profile';
