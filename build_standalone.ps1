<#
PowerShell helper: builds a self-contained Docker image that includes the `data/` directory.
It creates a temporary build context (copy of the repo including data), builds using
`Dockerfile.standalone`, then removes the temporary directory.

Usage (PowerShell):
  .\build_standalone.ps1 -ImageName shl-recommender:standalone
#>

param(
    [string]$ImageName = "shl-recommender:standalone",
    [string]$TempDir = "$env:TEMP\shl_build_ctx",
    [switch]$NoCleanup
)

Write-Host "Creating temporary build context at: $TempDir"
if (Test-Path $TempDir) { Remove-Item -Recurse -Force $TempDir }
New-Item -ItemType Directory -Path $TempDir | Out-Null

# Copy necessary files into temp context. Exclude virtualenv and .git to keep it small.
$excludes = @('.venv', 'venv', '.git', '.gitignore', '.vscode')
Get-ChildItem -Path . -Force | Where-Object { $excludes -notcontains $_.Name } | ForEach-Object {
    $dest = Join-Path $TempDir $_.Name
    if ($_.PSIsContainer) {
        Copy-Item -Path $_.FullName -Destination $dest -Recurse -Force
    } else {
        Copy-Item -Path $_.FullName -Destination $dest -Force
    }
}

Write-Host "Building Docker image: $ImageName"
docker build -t $ImageName -f Dockerfile.standalone $TempDir
$exitCode = $LASTEXITCODE

if (-not $NoCleanup) {
    Write-Host "Cleaning up temporary build context: $TempDir"
    Remove-Item -Recurse -Force $TempDir
} else {
    Write-Host "Temporary build context left at: $TempDir"
}

if ($exitCode -ne 0) {
    Write-Error "Docker build failed with exit code $exitCode"
    exit $exitCode
}

Write-Host "Successfully built $ImageName"
