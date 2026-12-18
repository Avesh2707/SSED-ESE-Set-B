param(
    [string]$EnvFile = ".env",
    [string]$Namespace = "food-ordering"
)

Set-StrictMode -Version Latest
$ErrorActionPreference = "Stop"

if (-not (Test-Path $EnvFile)) {
    throw "Missing '$EnvFile'. Copy .env.example to .env and set database credentials first."
}

$vars = @{}
Get-Content $EnvFile | ForEach-Object {
    $line = $_.Trim()
    if ($line -and -not $line.StartsWith("#") -and $line.Contains("=")) {
        $idx = $line.IndexOf("=")
        $k = $line.Substring(0, $idx).Trim()
        $v = $line.Substring($idx + 1).Trim().Trim('"').Trim("'")
        $vars[$k] = $v
    }
}

foreach ($required in @("MYSQL_DATABASE", "MYSQL_USER", "MYSQL_PASSWORD", "MYSQL_ROOT_PASSWORD")) {
    if (-not $vars.ContainsKey($required) -or [string]::IsNullOrWhiteSpace($vars[$required])) {
        throw "Required key '$required' is missing or empty in $EnvFile."
    }
}

kubectl create namespace $Namespace --dry-run=client -o yaml | kubectl apply -f - | Out-Null

kubectl create secret generic mysql-secret `
    --namespace $Namespace `
    --from-literal=MYSQL_DATABASE="$($vars['MYSQL_DATABASE'])" `
    --from-literal=MYSQL_USER="$($vars['MYSQL_USER'])" `
    --from-literal=MYSQL_PASSWORD="$($vars['MYSQL_PASSWORD'])" `
    --from-literal=MYSQL_ROOT_PASSWORD="$($vars['MYSQL_ROOT_PASSWORD'])" `
    --from-literal=SPRING_DATASOURCE_USERNAME="$($vars['MYSQL_USER'])" `
    --from-literal=SPRING_DATASOURCE_PASSWORD="$($vars['MYSQL_PASSWORD'])" `
    --dry-run=client -o yaml | kubectl apply -f -

Write-Output "Secret 'mysql-secret' applied cleanly in namespace '$Namespace' from '$EnvFile'."
