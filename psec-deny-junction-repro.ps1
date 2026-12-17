# Minimal repro: CreateProcessSecurityEnvironment returns E_ACCESSDENIED (0x80070005)
# when an fs_deny path ends in the DOS device name "nul" (for example C:\Users\Public\nul),
# or when it is a legacy Windows junction that has an "Everyone: Deny List folder" ACE
# (for example C:\Users\Default User).
# Run in a normal (not elevated) PowerShell window. The script creates no files.
# Spec format: ProcessSecurityEnvironment.fbs (file identifier "PSEC"), schema version 1.2.

Add-Type @"
using System; using System.Runtime.InteropServices;
public static class PsecRepro {
  [DllImport("processmodel.dll")] public static extern int CreateProcessSecurityEnvironment(byte[] spec, uint size, int flags, out IntPtr env);
  [DllImport("processmodel.dll")] public static extern void CloseProcessSecurityEnvironment(IntPtr env);
}
"@

function ConvertFrom-Hex([string]$h) {
  $b = New-Object byte[] ($h.Length / 2)
  for ($i = 0; $i -lt $b.Length; $i++) { $b[$i] = [Convert]::ToByte($h.Substring($i * 2, 2), 16) }
  return $b
}

$specs = [ordered]@{
  # fs_read_write = ["C:\PsecRepro"]
  'PASS: rw only'                          = '180000005053454300000e000c00080000000000000004000e000000080000000100020001000000040000000c000000433a5c50736563526570726f00000000'
  # fs_read_write = ["C:\PsecRepro"], fs_deny = ["C:\Users\Default User"]
  'FAIL: rw + deny C:\Users\Default User'  = '1c000000505345430000120010000c00000000000000080000000400120000000c0000002c00000001000200010000000400000015000000433a5c55736572735c44656661756c74205573657200000001000000040000000c000000433a5c50736563526570726f00000000'
  # fs_read_write = ["C:\PsecRepro"], fs_deny = ["C:\Users\Public\nul"]  (DOS device name; no file needed)
  'FAIL: rw + deny C:\Users\Public\nul'    = '1c000000505345430000120010000c00000000000000080000000400120000000c0000002800000001000200010000000400000013000000433a5c55736572735c5075626c69635c6e756c0001000000040000000c000000433a5c50736563526570726f00000000'
}

foreach ($name in $specs.Keys) {
  $bytes = ConvertFrom-Hex $specs[$name]
  $env = [IntPtr]::Zero
  $hr = [PsecRepro]::CreateProcessSecurityEnvironment($bytes, [uint32]$bytes.Length, 0, [ref]$env)
  if ($env -ne [IntPtr]::Zero) { [PsecRepro]::CloseProcessSecurityEnvironment($env) }
  '{0,-40} HRESULT = 0x{1:X8}' -f $name, $hr
}
