# Get-ServerStatus

A small PowerShell script that shows which Windows servers are online, and which ones you can manage remotely.

Ping alone can mislead you. Some healthy servers block it, and some that answer it can't be managed. This script tests ping and the PowerShell remoting port together. It is read-only and changes nothing on your servers.

## Use it

Check a few servers:

```powershell
.\Get-ServerStatus.ps1 -ComputerName SERVER01, SERVER02
```

Check a list, with one name per line in a text file:

```powershell
.\Get-ServerStatus.ps1 -Path .\servers.txt
```

Show only the problems:

```powershell
.\Get-ServerStatus.ps1 -Path .\servers.txt | Where-Object Status -ne 'Online'
```

Save the results:

```powershell
.\Get-ServerStatus.ps1 -Path .\servers.txt | Export-Csv .\status.csv -NoTypeInformation
```

## What the results mean

| Status | Meaning |
|---|---|
| Online | The port is open, so remoting should be reachable |
| Warning | The server answers ping, but the port did not answer |
| No answer | Neither test got an answer |

**No answer** doesn't always mean the server is down. The name may be wrong, or a firewall may be in the way. Treat it as a reason to look.

## Options

| Option | Default | Use |
|---|---|---|
| `-Port` | 5985 | Test another port, such as 5986 for remoting over HTTPS or 443 for a web server |
| `-TimeoutMs` | 2000 | Wait longer on slow links |

## What you need

Windows PowerShell 5.1, and network access to the servers. The script doesn't sign in to them, so it needs no administrator rights on them. Try it on test servers first.

## Want the full toolkit?

This script is adapted from my book, **The Server Toolkit: Build Your Own PowerShell Script Bundle**. The book adds checks for full disks, stopped services, unexpected restarts, administrator access and missing agents, then puts them all in one menu and report.

[Get the book and scripts on Gumroad ($12)](https://ibaadullahdavids.gumroad.com/l/wppwfk)

## License

This script is free to use under the MIT License. The book and its other scripts have their own license.

Created with the help of AI tools. Not affiliated with or endorsed by Microsoft.
