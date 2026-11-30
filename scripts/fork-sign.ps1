# Signs the locally built Bloom installer and app with a personal self-signed
# code-signing certificate (CurrentUser store). The certificate is trusted only on
# this PC: it proves the binaries were built here from this fork, not that a
# public authority vouches for them.
#   pwsh -File scripts\fork-sign.ps1 <file.exe> [more files...]
param([Parameter(Mandatory)][string[]]$Files)
$ErrorActionPreference = 'Stop'
$subject = 'CN=JalfMVZ Bloom Fork (local build)'
$cert = Get-ChildItem Cert:\CurrentUser\My -CodeSigningCert | Where-Object Subject -eq $subject | Select-Object -First 1
if (-not $cert) {
    $cert = New-SelfSignedCertificate -Type CodeSigningCert -Subject $subject -CertStoreLocation Cert:\CurrentUser\My `
        -KeyAlgorithm RSA -KeyLength 3072 -HashAlgorithm SHA256 -NotAfter (Get-Date).AddYears(5)
    $cer = Join-Path $env:TEMP 'bloom-fork-sign.cer'
    Export-Certificate -Cert $cert -FilePath $cer | Out-Null
    # Trust it for this user only (Windows shows a confirmation dialog for the Root store).
    Import-Certificate -FilePath $cer -CertStoreLocation Cert:\CurrentUser\Root | Out-Null
    Import-Certificate -FilePath $cer -CertStoreLocation Cert:\CurrentUser\TrustedPublisher | Out-Null
    Remove-Item $cer
}
foreach ($f in $Files) {
    $r = Set-AuthenticodeSignature -FilePath $f -Certificate $cert -HashAlgorithm SHA256
    "{0}: {1}" -f (Split-Path $f -Leaf), $r.Status
}
