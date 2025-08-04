function Clean-ImageMetadata {
    param (
        [Parameter(Mandatory)]
        [string[]]$Files
    )

    # Supported image extensions
    $supportedExts = ".jpg", ".jpeg", ".png", ".bmp", ".gif"

    # Initialize logs folder
    if (-not $PSScriptRoot) { $PSScriptRoot = $PWD.Path }
    $errorFolder = Join-Path $PSScriptRoot "Error Logs"
    $successFolder = Join-Path $PSScriptRoot "Success Logs"
    foreach ($folder in @($errorFolder, $successFolder)) {
        if (-not (Test-Path $folder)) {
            New-Item -ItemType Directory -Path $folder | Out-Null
        }
    }

    # Load System.Drawing
    Add-Type -AssemblyName System.Drawing

    foreach ($file in $Files) {
        try {
            # Validate file
            if (-not (Test-Path $file)) {
                Write-Host "`nFile not found: $file" -ForegroundColor Yellow
                continue
            }

            $ext = [System.IO.Path]::GetExtension($file).ToLower()
            if ($supportedExts -notcontains $ext) {
                Write-Host "`nUnsupported file type: $ext" -ForegroundColor Yellow
                continue
            }

            $dir = Split-Path $file
            $name = [System.IO.Path]::GetFileNameWithoutExtension($file)
            $cleanedPath = Join-Path $dir "$name-cleaned$ext"

            # Confirm overwrite
            if (Test-Path $cleanedPath) {
                $overwrite = Read-Host "File already exists: $cleanedPath. Overwrite? [Y/N]"
                if ($overwrite -ne "Y") {
                    Write-Host "Skipped: $file" -ForegroundColor Cyan
                    continue
                }
            }

            # Load image
            $img = [System.Drawing.Image]::FromFile($file)

            # Optional metadata display
            $metaChoice = Read-Host "Show metadata before cleaning for $name$ext? [Y/N]"
            if ($metaChoice -eq "Y") {
                foreach ($prop in $img.PropertyItems) {
                    Write-Host "  Property ID: $($prop.Id), Length: $($prop.Len)"
                }
            }

            # Save cleaned image
            $img.Save($cleanedPath, $img.RawFormat)
            $img.Dispose()

            # Log success
            $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            $message = "[$timestamp] Cleaned: $file -> $cleanedPath`n"
            $logPath = Join-Path $successFolder "success-log.txt"
            Add-Content -Path $logPath -Value $message

            Write-Host "`nMetadata stripped. Saved as: $cleanedPath" -ForegroundColor Green
        }
        catch {
            # Determine error log name
            $existingLogs = Get-ChildItem $errorFolder -Filter "*.txt" |
                Where-Object { $_.BaseName -match '^\d+$' } |
                Sort-Object { [int]$_.BaseName }
            $nextIndex = if ($existingLogs.Count -eq 0) { 1 } else {
                [int]::Parse($existingLogs[-1].BaseName) + 1
            }
            $logName = "{0:D2}.txt" -f $nextIndex
            $logPath = Join-Path $errorFolder $logName

            # Write error
            $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            $message = @"
[$timestamp]
File: $file
Error: $($_.Exception.Message)

"@
            $message | Out-File -FilePath $logPath -Encoding UTF8

            Write-Host "`nFailed to process image: $file" -ForegroundColor Red
            Write-Host "Error logged to: $logPath" -ForegroundColor DarkRed
        }
    }

    Read-Host -Prompt "`nAll done. Press Enter to exit"
    Clear-Host
}

# === Prompt user for input and call the function ===
$fileInput = Read-Host "Enter full image file path(s), separated by semicolon (;)"
$fileList = $fileInput -split ";" | ForEach-Object { $_.Trim() }
Clean-ImageMetadata -Files $fileList
