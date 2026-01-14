# PowerShell script to configure RV THERE YET? max players
# Prompts for max players and optionally sets files to read-only

# ASCII Splash Screen
Clear-Host
Write-Host ""
Write-Host "╔═════════════════════╗" -ForegroundColor White -BackgroundColor DarkGreen
Write-Host "║" -ForegroundColor White -BackgroundColor DarkGreen -NoNewline
Write-Host "    RV THERE YET?    " -ForegroundColor White -BackgroundColor DarkGreen -NoNewline
Write-Host "║" -ForegroundColor White -BackgroundColor DarkGreen
Write-Host "╚═════════════════════╝" -ForegroundColor White -BackgroundColor DarkGreen
Write-Host ""

# Prompt for max number of players (4-10)
do {
    $maxPlayers = Read-Host "Max number of players (4-10)"
    $maxPlayers = [int]$maxPlayers
    if ($maxPlayers -lt 4 -or $maxPlayers -gt 10) {
        Write-Host "Please enter a number between 4 and 10." -ForegroundColor Yellow
    }
} while ($maxPlayers -lt 4 -or $maxPlayers -gt 10)

# Prompt for read-only setting
do {
    $setReadOnly = Read-Host "Set files to read only? (Y/N)"
    $setReadOnly = $setReadOnly.ToUpper()
    if ($setReadOnly -ne "Y" -and $setReadOnly -ne "N") {
        Write-Host "Please enter Y or N." -ForegroundColor Yellow
    }
} while ($setReadOnly -ne "Y" -and $setReadOnly -ne "N")

# Check if the target directory exists
$targetDir = "$env:LOCALAPPDATA\Ride\Saved\Config\Windows"

Write-Host "`nChecking directory: $targetDir" -ForegroundColor Cyan

if (-not (Test-Path $targetDir)) {
    Write-Host "ERROR: Directory does not exist!" -ForegroundColor Red
    Write-Host "The default path '$targetDir' was not found." -ForegroundColor Yellow

    # Prompt for correct path
    do {
        $targetDir = Read-Host "`nPlease enter the correct directory path"

        if (-not (Test-Path $targetDir)) {
            Write-Host "ERROR: Path '$targetDir' does not exist. Please try again." -ForegroundColor Red
        }
    } while (-not (Test-Path $targetDir))

    Write-Host "Directory found: $targetDir" -ForegroundColor Green
}

Set-Location $targetDir

# Content to append
$contentToAppend = @"

[/script/engine.gamesession]
MaxPlayers=$maxPlayers
"@

# Define the files to modify
$files = @("Game.ini", "GameUserSettings.ini")

foreach ($file in $files) {
    $filePath = Join-Path $targetDir $file

    Write-Host "`nProcessing $file..." -ForegroundColor Cyan

    # Create Game.ini if it doesn't exist
    if (-not (Test-Path $filePath)) {
        Write-Host "$file does not exist. Creating file..." -ForegroundColor Yellow
        try {
            New-Item -ItemType File -Path $filePath -Force | Out-Null
            Write-Host "$file created successfully." -ForegroundColor Green
        } catch {
            Write-Host "Error creating ${file}: $_" -ForegroundColor Red
            continue
        }
    } else {
        # If file exists and is read-only, temporarily remove read-only attribute
        $fileItem = Get-Item $filePath
        if ($fileItem.IsReadOnly) {
            Write-Host "$file is currently read-only. Temporarily removing read-only attribute..." -ForegroundColor Yellow
            $fileItem.IsReadOnly = $false
        }
    }

    # Read the file content
    $content = Get-Content -Path $filePath -Raw -ErrorAction SilentlyContinue

    # Check if the section already exists
    if ($content -match '\[/script/engine\.gamesession\]') {
        Write-Host "$file already contains [/script/engine.gamesession] section." -ForegroundColor Yellow

        # Check if MaxPlayers setting exists in the section
        if ($content -match '(?s)\[/script/engine\.gamesession\].*?MaxPlayers=(\d+)') {
            $currentMaxPlayers = $matches[1]
            Write-Host "Current MaxPlayers value: $currentMaxPlayers" -ForegroundColor Yellow

            # Update the MaxPlayers value
            $content = $content -replace 'MaxPlayers=\d+', "MaxPlayers=$maxPlayers"

            try {
                Set-Content -Path $filePath -Value $content -NoNewline
                Write-Host "MaxPlayers updated from $currentMaxPlayers to $maxPlayers in $file." -ForegroundColor Green
            } catch {
                Write-Host "Error updating MaxPlayers in ${file}: $_" -ForegroundColor Red
                continue
            }
        } else {
            # Section exists but MaxPlayers doesn't, add it to the section
            Write-Host "MaxPlayers not found in section. Adding it..." -ForegroundColor Yellow
            $content = $content -replace '\[/script/engine\.gamesession\]', "[/script/engine.gamesession]`r`nMaxPlayers=$maxPlayers"

            try {
                Set-Content -Path $filePath -Value $content -NoNewline
                Write-Host "MaxPlayers added to existing section in $file." -ForegroundColor Green
            } catch {
                Write-Host "Error adding MaxPlayers to ${file}: $_" -ForegroundColor Red
                continue
            }
        }
    } else {
        # Section doesn't exist, append it
        try {
            Add-Content -Path $filePath -Value $contentToAppend
            Write-Host "Section and MaxPlayers appended to $file successfully." -ForegroundColor Green
        } catch {
            Write-Host "Error appending content to ${file}: $_" -ForegroundColor Red
            continue
        }
    }

    # Set to read-only if requested
    if ($setReadOnly -eq "Y") {
        try {
            $fileItem = Get-Item $filePath
            $fileItem.IsReadOnly = $true
            Write-Host "$file set to read-only." -ForegroundColor Green
        } catch {
            Write-Host "Error setting ${file} to read-only: $_" -ForegroundColor Red
        }
    }
}

Write-Host "`nConfiguration complete!" -ForegroundColor Green
Write-Host "MaxPlayers set to: $maxPlayers" -ForegroundColor Cyan
Write-Host "Files set to read-only: $setReadOnly" -ForegroundColor Cyan
