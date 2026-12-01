# سكربت مزامنة كود Flutter من D:\projects\bunyan_app إلى فرع frontend في D:\projects\Bunyan
$source = "D:\projects\bunyan_app"
$dest   = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "Syncing clean Flutter source from $source -> $dest ..."
robocopy $source $dest /MIR /XD build .dart_tool .idea .gradle ephemeral .plugin_symlinks .git docs /XF *.apk *.iml .flutter-plugins .flutter-plugins-dependencies sync_from_local.ps1 /NFL /NDL /NJH /NJS

$exitCode = $LASTEXITCODE
if ($exitCode -lt 8) {
    Write-Host "Sync completed cleanly (robocopy exit code: $exitCode)."
    exit 0
} else {
    Write-Error "Robocopy failed with exit code: $exitCode"
    exit $exitCode
}
