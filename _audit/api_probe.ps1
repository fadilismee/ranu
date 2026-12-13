# API security & robustness probe (api-analyzer / api-security-patterns / api-ratelimit-helper)
# Non-destructive: writes back identical config, uses invalid payloads that must be rejected.
$ErrorActionPreference = 'Continue'
$results = @()
function Probe($name, $method, $url, $body = $null, $headers = @{}) {
  try {
    $p = @{ Uri = $url; Method = $method; UseBasicParsing = $true; TimeoutSec = 10; Headers = $headers }
    if ($body -ne $null) { $p.Body = $body; $p.ContentType = 'application/json' }
    $r = Invoke-WebRequest @p
    return [pscustomobject]@{ Test = $name; Status = $r.StatusCode; Note = ($r.Content.Substring(0, [Math]::Min(120, $r.Content.Length))) ; Headers = $r.Headers }
  } catch {
    $code = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 'ERR' }
    return [pscustomobject]@{ Test = $name; Status = $code; Note = $_.Exception.Message; Headers = $null }
  }
}

$R = 'http://localhost:5175'
$V = 'http://localhost:5173'

# 1. Unauthenticated write (idempotent): read config then PUT it back unchanged without any token
$cfg = (Invoke-RestMethod "$R/api/portal/system-config").data | ConvertTo-Json -Depth 6 -Compress
$results += Probe 'Rust PUT system-config tanpa token (no-op)' PUT "$R/api/portal/system-config" $cfg

# 2. Unauthenticated read of sensitive data
$results += Probe 'Rust GET users (PII anak) tanpa token' GET "$R/api/portal/users"
$results += Probe 'Rust GET child-reports tanpa token' GET "$R/api/portal/child-reports"

# 3. Input validation (should be 4xx, must not create rows)
$results += Probe 'Rust POST programs body kosong' POST "$R/api/portal/programs" '{}'
$results += Probe 'Rust POST programs JSON rusak' POST "$R/api/portal/programs" '{"title":'
$results += Probe 'Rust POST contribute amount negatif ke id fiktif' POST "$R/api/portal/donations/__tidak_ada__/contribute" '{"amountIdr":-5000000}'
$results += Probe 'Rust PATCH user fiktif' PATCH "$R/api/portal/users/__tidak_ada__" '{"xp":1}'
$results += Probe 'Rust DELETE program fiktif' DELETE "$R/api/portal/programs/__tidak_ada__"

# 4. CORS from a hostile origin
$results += Probe 'CORS dari origin asing (evil.example)' GET "$R/api/portal/overview" $null @{ Origin = 'https://evil.example' }

# 5. Vite youth API: auth required?
$results += Probe 'Vite GET youth/profile tanpa token' GET "$V/api/youth/profile"
$results += Probe 'Vite GET portal/child-reports tanpa token' GET "$V/api/portal/child-reports"
$results += Probe 'Vite POST auth/login salah password' POST "$V/api/auth/login" '{"username":"__audit_nouser__","password":"x"}'

$results | Select-Object Test, Status, @{n='Note';e={($_.Note -replace '\s+',' ')}} | Format-Table -AutoSize -Wrap | Out-String -Width 220

# 6. Rate limiting: 60 rapid requests
$codes = @{}
$sw = [Diagnostics.Stopwatch]::StartNew()
1..60 | ForEach-Object {
  try { $c = (Invoke-WebRequest "$R/api/portal/overview" -UseBasicParsing -TimeoutSec 5).StatusCode } catch { $c = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 'ERR' } }
  $codes["$c"] = 1 + [int]$codes["$c"]
}
$sw.Stop()
"Rate limit test: 60 req dalam $([int]$sw.Elapsed.TotalMilliseconds) ms -> " + (($codes.GetEnumerator() | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ', ')

# 7. Login brute force on Vite (10 wrong attempts)
$lc = @{}
1..10 | ForEach-Object {
  try { $c = (Invoke-WebRequest "$V/api/auth/login" -Method POST -ContentType 'application/json' -Body '{"username":"__audit_nouser__","password":"wrong"}' -UseBasicParsing -TimeoutSec 5).StatusCode } catch { $c = if ($_.Exception.Response) { [int]$_.Exception.Response.StatusCode } else { 'ERR' } }
  $lc["$c"] = 1 + [int]$lc["$c"]
}
"Brute force login 10x -> " + (($lc.GetEnumerator() | ForEach-Object { "$($_.Key)x$($_.Value)" }) -join ', ')

# 8. Security headers
foreach ($u in @("$R/api/portal/overview", "$V/api/youth/competitions", 'http://localhost:5176/dashboard/overview')) {
  try { $h = (Invoke-WebRequest $u -UseBasicParsing -TimeoutSec 10).Headers } catch { $h = @{} }
  $want = 'Strict-Transport-Security','X-Content-Type-Options','X-Frame-Options','Content-Security-Policy','Referrer-Policy'
  $missing = $want | Where-Object { -not $h.ContainsKey($_) }
  "Headers $u -> hilang: " + ($(if ($missing) { $missing -join ', ' } else { 'tidak ada' })) + " | ACAO=" + $h['Access-Control-Allow-Origin']
}
