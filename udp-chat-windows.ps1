# Requer PowerShell 5+ e permissao para Get-NetIPAddress

function Convert-IpToUInt32 {
  param([string]$ip)
  $bytes = [System.Net.IPAddress]::Parse($ip).GetAddressBytes()
  [Array]::Reverse($bytes)
  [BitConverter]::ToUInt32($bytes, 0)
}

function Convert-UInt32ToIp {
  param([uint32]$value)
  $bytes = [BitConverter]::GetBytes($value)
  [Array]::Reverse($bytes)
  ([System.Net.IPAddress]::new($bytes)).ToString()
}

function Get-Broadcast {
  param([string]$ip, [int]$prefix)
  $ipUint = Convert-IpToUInt32 $ip
  $mask = if ($prefix -eq 0) { 0 } else { [uint32]([uint64]0xFFFFFFFF -shl (32 - $prefix)) }
  $network = $ipUint -band $mask
  $broadcast = $network -bor (-bnot $mask)
  Convert-UInt32ToIp $broadcast
}

$port = Read-Host "Porta UDP (ex: 5000)"
$nick = Read-Host "Seu nick"

$ifaces = Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue |
  Where-Object { $_.IPAddress -ne "127.0.0.1" -and $_.PrefixLength -ge 0 } |
  ForEach-Object {
    $brd = Get-Broadcast -ip $_.IPAddress -prefix $_.PrefixLength
    [PSCustomObject]@{
      IfIndex = $_.InterfaceIndex
      IP      = $_.IPAddress
      Prefix  = $_.PrefixLength
      Bcast   = $brd
    }
  }

if (-not $ifaces -or $ifaces.Count -eq 0) {
  Write-Host "Nenhuma interface IPv4 encontrada."
  exit 1
}

Write-Host "Interfaces com broadcast:"
for ($i=0; $i -lt $ifaces.Count; $i++) {
  $item = $ifaces[$i]
  Write-Host ("[{0}] IfIndex:{1}  IP:{2}/{3}  BCAST:{4}" -f ($i+1), $item.IfIndex, $item.IP, $item.Prefix, $item.Bcast)
}

$sel = [int](Read-Host "Escolha o numero da interface")
$idx = $sel - 1
if ($idx -lt 0 -or $idx -ge $ifaces.Count) {
  Write-Host "Selecao invalida."
  exit 1
}

$chosen = $ifaces[$idx]
$bcastIp = $chosen.Bcast

$localEndpoint = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Parse($chosen.IP), [int]$port)
$receiver = New-Object System.Net.Sockets.UdpClient($localEndpoint)
$receiver.EnableBroadcast = $true

$receiveCallback = [System.AsyncCallback]{
  param($ar)
  $client = $ar.AsyncState
  $remote = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Any, 0)
  try {
    $bytes = $client.EndReceive($ar, [ref]$remote)
    $msg = [System.Text.Encoding]::UTF8.GetString($bytes)
    $ts = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
    Write-Host "`n[$ts] [$($remote.Address)] $msg"
  } catch {
  }
  $client.BeginReceive($receiveCallback, $client) | Out-Null
}

$receiver.BeginReceive($receiveCallback, $receiver) | Out-Null

$sender = New-Object System.Net.Sockets.UdpClient
$sender.EnableBroadcast = $true
$endpoint = New-Object System.Net.IPEndPoint([System.Net.IPAddress]::Parse($bcastIp), [int]$port)

Write-Host "Digite mensagens. Use /quit para sair."
while ($true) {
  $line = Read-Host
  if ($line -eq "/quit") { break }
  $ts = (Get-Date).ToString("yyyy-MM-dd HH:mm:ss")
  $data = [System.Text.Encoding]::UTF8.GetBytes("[$ts] [$nick] $line")
  [void]$sender.Send($data, $data.Length, $endpoint)
}

$receiver.Close()
$sender.Close()
