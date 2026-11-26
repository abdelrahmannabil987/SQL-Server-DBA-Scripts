/*******************************************************************************
 Script      : Know_Server_IP
 Purpose     : Show the server's machine name, SQL instance name, the IP and
               TCP port SQL Server is listening on, and the IP of the client
               running this query.
 Scope       : Current connection (read only - safe to run at any time).
 Notes       :
   - The IP/port values come from the CURRENT connection:
       * If you connect locally via Shared Memory, ServerIP / ServerPort /
         ClientIP return NULL or "<local machine>".
       * Connect over TCP (e.g. tcp:ServerName) to get real values.
   - On a server with several IPs, ServerIP is the one used by this
     connection only.
   - ServerName includes the instance name for named instances
     (e.g. SERVER01\INST1).
*******************************************************************************/

SELECT
    SERVERPROPERTY('MachineName')            AS MachineName,   -- Windows host name
    SERVERPROPERTY('ServerName')             AS ServerName,    -- Host\Instance name
    CONNECTIONPROPERTY('local_net_address')  AS ServerIP,      -- server IP used by this connection
    CONNECTIONPROPERTY('local_tcp_port')     AS ServerPort,    -- SQL Server TCP port (default 1433)
    CONNECTIONPROPERTY('client_net_address') AS ClientIP;      -- IP of the machine running the query
