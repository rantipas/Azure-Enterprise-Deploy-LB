param(
    [string]$dbName,
    [string]$user,
    [string]$password
    # Note: We removed $serverName from params because we will find it automatically
)

$resourceGroup = "app-grp"
$ruleName = "DevOpsAgentRule"

try {
    # 1. Dynamically Find the SQL Server
    Write-Host "Searching for SQL Server in resource group '$resourceGroup'..."
    $sqlServerConfig = Get-AzSqlServer -ResourceGroupName $resourceGroup
    
    if (-not $sqlServerConfig) {
        throw "No SQL Server found in resource group '$resourceGroup'."
    }
    
    # Handle case where there might be multiple (though unlikely in this setup)
    $serverName = $sqlServerConfig[0].ServerName
    Write-Host "Found SQL Server: $serverName"

    # 2. Get Agent IP
    Write-Host "Detecting Agent IP..."
    $agentIP = (Invoke-WebRequest -Uri "https://api.ipify.org").Content
    Write-Host "Agent IP is: $agentIP"

    # 3. Add Firewall Rule (Using Native PowerShell)
    Write-Host "Adding Firewall Rule..."
    New-AzSqlServerFirewallRule -ResourceGroupName $resourceGroup -ServerName $serverName -FirewallRuleName $ruleName -StartIpAddress $agentIP -EndIpAddress $agentIP
    
    Write-Host "Waiting 30 seconds for firewall propagation..."
    Start-Sleep -Seconds 30

    # 4. Connect to Database
    $connString = "Server=tcp:$($serverName).database.windows.net,1433;Initial Catalog=$dbName;Persist Security Info=False;User ID=$user;Password=$password;MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"
    
    $conn = New-Object System.Data.SqlClient.SqlConnection
    $conn.ConnectionString = $connString
    $conn.Open()
    
    Write-Host "Connection Successful. Executing Query..."

    # 5. The SQL Query
    $query = @"
        IF NOT EXISTS (SELECT * FROM sysobjects WHERE name='Course' and xtype='U')
        BEGIN
            CREATE TABLE Course (id INT, name VARCHAR(50));
            INSERT INTO Course VALUES (1, 'AZ-104'), (2, 'AZ-204');
        END
"@

    $cmd = $conn.CreateCommand()
    $cmd.CommandText = $query
    $rows = $cmd.ExecuteNonQuery()
    
    Write-Host "SQL Command Executed. Rows affected: $rows"
    $conn.Close()
}
catch {
    Write-Error "SQL Execution Failed: $_"
    throw $_
}
finally {
    # 6. Clean up Firewall Rule
    # We check if $serverName was successfully found before trying to clean up
    if ($serverName) {
        Write-Host "Removing Firewall Rule..."
        $rule = Get-AzSqlServerFirewallRule -ResourceGroupName $resourceGroup -ServerName $serverName -FirewallRuleName $ruleName -ErrorAction SilentlyContinue
        if ($rule) {
            Remove-AzSqlServerFirewallRule -ResourceGroupName $resourceGroup -ServerName $serverName -FirewallRuleName $ruleName -Force
        }
    }
}