param($serverName, $dbName, $user, $password)

# 1. Open Firewall for Agent
$agentIP = (Invoke-WebRequest -Uri "https://api.ipify.org").Content
az sql server firewall-rule create --resource-group "app-grp" --server $serverName --name "DevOpsRule" --start-ip-address $agentIP --end-ip-address $agentIP
Start-Sleep -Seconds 15

# 2. Run SQL Logic
try {
    $conn = "Server=tcp:$($serverName).database.windows.net,1433;Initial Catalog=$dbName;Persist Security Info=False;User ID=$user;Password=$password;MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"
    $query = "IF NOT EXISTS (SELECT * FROM sysobjects WHERE name='Course' and xtype='U') CREATE TABLE Course (id INT, name VARCHAR(50)); INSERT INTO Course VALUES (1, 'AZ-104'), (2, 'AZ-204');"
    Invoke-Sqlcmd -ConnectionString $conn -Query $query
}
finally {
    # 3. Close Firewall
    az sql server firewall-rule delete --resource-group "app-grp" --server $serverName --name "DevOpsRule"
}