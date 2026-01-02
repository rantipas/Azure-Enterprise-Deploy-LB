param(
    [string]$serverName,
    [string]$dbName,
    [string]$user,
    [string]$password
)

# Configuration
$resourceGroup = "app-grp"
$ruleName = "DevOpsAgentRule"

try {
    # 1. Get Agent IP
    Write-Host "Detecting Agent IP..."
    $agentIP = (Invoke-WebRequest -Uri "https://api.ipify.org").Content
    Write-Host "Agent IP is: $agentIP"

    # 2. Add Firewall Rule using Azure PowerShell (Not CLI)
    Write-Host "Adding Firewall Rule..."
    New-AzSqlServerFirewallRule -ResourceGroupName $resourceGroup -ServerName $serverName -FirewallRuleName $ruleName -StartIpAddress $agentIP -EndIpAddress $agentIP
    
    # Wait for rule to propagate
    Write-Host "Waiting 30 seconds for firewall propagation..."
    Start-Sleep -Seconds 30

    # 3. Connect to Database using .NET (More stable than Invoke-Sqlcmd)
    $connString = "Server=tcp:$($serverName).database.windows.net,1433;Initial Catalog=$dbName;Persist Security Info=False;User ID=$user;Password=$password;MultipleActiveResultSets=False;Encrypt=True;TrustServerCertificate=False;Connection Timeout=30;"
    
    $conn = New-Object System.Data.SqlClient.SqlConnection
    $conn.ConnectionString = $connString
    $conn.Open()
    
    Write-Host "Connection Successful. Executing Query..."

    # 4. The SQL Query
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
    # Even if it fails, we want to proceed to 'finally' to close the firewall
    throw $_
}
finally {
    # 5. Clean up Firewall Rule
    Write-Host "Removing Firewall Rule..."
    # Check if rule exists before trying to delete to avoid errors
    $rule = Get-AzSqlServerFirewallRule -ResourceGroupName $resourceGroup -ServerName $serverName -FirewallRuleName $ruleName -ErrorAction SilentlyContinue
    if ($rule) {
        Remove-AzSqlServerFirewallRule -ResourceGroupName $resourceGroup -ServerName $serverName -FirewallRuleName $ruleName -Force
    }
}