# Creates a self-signed code-signing certificate for the Snapmaker Orca fork.
# Run in a normal (not admin) PowerShell window on your PC.
# - The certificate is limited to code signing (no website or email use).
# - Your PC trusts it for your Windows user only.
# - The private key goes to your clipboard for the GitHub secret, then is removed from this PC.
$ErrorActionPreference = 'Stop'
$dir = Join-Path $env:USERPROFILE 'Documents\OrcaSigning'
New-Item -ItemType Directory -Force -Path $dir | Out-Null

$cert = New-SelfSignedCertificate -Type CodeSigningCert `
  -Subject 'CN=Brian (Snapmaker Orca fork)' `
  -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 `
  -NotAfter (Get-Date).AddYears(5) `
  -KeyExportPolicy Exportable -CertStoreLocation Cert:\CurrentUser\My

$bytes = New-Object byte[] 24
[Security.Cryptography.RNGCryptoServiceProvider]::new().GetBytes($bytes)
$pw = [Convert]::ToBase64String($bytes)

$pfx = Join-Path $dir 'orca-signing.pfx'
$cer = Join-Path $dir 'orca-signing.cer'
Export-PfxCertificate -Cert $cert -FilePath $pfx -Password (ConvertTo-SecureString $pw -AsPlainText -Force) | Out-Null
Export-Certificate -Cert $cert -FilePath $cer | Out-Null

# Trust the public certificate for your Windows user (Windows asks you to confirm once).
Import-Certificate -FilePath $cer -CertStoreLocation Cert:\CurrentUser\Root | Out-Null
Import-Certificate -FilePath $cer -CertStoreLocation Cert:\CurrentUser\TrustedPublisher | Out-Null

[Convert]::ToBase64String([IO.File]::ReadAllBytes($pfx)) | Set-Clipboard
Write-Host "`nStep 1: the private key is on your clipboard."
Write-Host "Paste it as the secret WINDOWS_SIGN_PFX_BASE64, then come back here."
Read-Host 'Press Enter when it is saved'

Set-Clipboard -Value $pw
Write-Host "`nStep 2: the password is on your clipboard."
Write-Host "Paste it as the secret WINDOWS_SIGN_PFX_PASSWORD."
Read-Host 'Press Enter when it is saved'

# Remove the private key from this PC; GitHub now holds the only copy.
Set-Clipboard -Value ' '
Remove-Item $pfx -Force
Remove-Item "Cert:\CurrentUser\My\$($cert.Thumbprint)" -DeleteKey
Write-Host "`nDone. Kept only the public certificate: $cer"
