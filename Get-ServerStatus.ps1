<#
.SYNOPSIS
    Shows which Windows servers are online, and which can be managed remotely.

.DESCRIPTION
    Tests ping and the PowerShell remoting port (5985 by default) for each server.
    All tests start together, so a long list doesn't take long to check.
    Read-only: nothing is changed on any server.

.PARAMETER ComputerName
    One or more server names.

.PARAMETER Path
    A text file with one server name per line. Blank lines and lines starting with # are skipped.

.PARAMETER Port
    The TCP port to test. Use 5986 for remoting over HTTPS.

.PARAMETER TimeoutMs
    How long to wait for answers, in milliseconds.

.EXAMPLE
    .\Get-ServerStatus.ps1 -ComputerName SERVER01, SERVER02

.EXAMPLE
    .\Get-ServerStatus.ps1 -Path .\servers.txt | Where-Object Status -ne 'Online'

.EXAMPLE
    .\Get-ServerStatus.ps1 -Path .\servers.txt | Export-Csv .\status.csv -NoTypeInformation

.LINK
    https://ibaadullahdavids.gumroad.com/l/wppwfk
#>
[CmdletBinding(DefaultParameterSetName = 'Name')]
param(
    [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'Name')]
    [string[]]$ComputerName,

    [Parameter(Mandatory = $true, ParameterSetName = 'File')]
    [string]$Path,

    [ValidateRange(1, 65535)]
    [int]$Port = 5985,

    [ValidateRange(100, 60000)]
    [int]$TimeoutMs = 2000
)

if ($PSCmdlet.ParameterSetName -eq 'File') {
    $ComputerName = @(Get-Content -LiteralPath $Path -ErrorAction Stop)
}

$names = @(
    $ComputerName |
        ForEach-Object { "$_".Trim() } |
        Where-Object { $_ -and -not $_.StartsWith('#') } |
        Select-Object -Unique
)

if ($names.Count -eq 0) {
    Write-Warning 'No server names to check.'
    return
}

# Start every test first, then collect the answers
$clock = [System.Diagnostics.Stopwatch]::StartNew()
$tests = @(
    foreach ($name in $names) {
        $ping   = New-Object System.Net.NetworkInformation.Ping
        $client = New-Object System.Net.Sockets.TcpClient
        [pscustomobject]@{
            Name     = $name
            Ping     = $ping
            Client   = $client
            PingTask = $ping.SendPingAsync($name, $TimeoutMs)
            PortTask = $client.ConnectAsync($name, $Port)
        }
    }
)

foreach ($test in $tests) {
    $pingOk = $false
    $portOk = $false

    try { $pingOk = $test.PingTask.GetAwaiter().GetResult().Status -eq 'Success' }
    catch { $pingOk = $false }

    # All servers share one time limit, so slow ones don't add up
    $left = [int][Math]::Max(0, $TimeoutMs - $clock.ElapsedMilliseconds)
    try { $portOk = $test.PortTask.Wait($left) -and $test.Client.Connected }
    catch { $portOk = $false }

    $test.Client.Close()
    $test.Ping.Dispose()

    if ($portOk) {
        $status = 'Online'
        $detail = "Port $Port is open"
        if (-not $pingOk) { $detail += ' (no answer to ping)' }
    }
    elseif ($pingOk) {
        $status = 'Warning'
        $detail = "Answers ping, but port $Port did not answer"
    }
    else {
        $status = 'No answer'
        $detail = "No answer to ping or on port $Port"
    }

    [pscustomobject]@{
        Server  = $test.Name
        Status  = $status
        Ping    = $pingOk
        Port    = $portOk
        Detail  = $detail
        Checked = Get-Date
    }
}
