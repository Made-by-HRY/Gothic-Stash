<#
.SYNOPSIS
    Troubleshooting script for the Steam version of The Chronicles Of Myrtana: Archolos.

.DESCRIPTION
    Run with -Help to see all options and examples.
#>
[CmdletBinding(SupportsShouldProcess = $true, PositionalBinding = $false)]
param(
    [string]$GameDir,
    [string]$SteamDir,
    [string]$ListFile,
    [string]$LogFile,
    [string]$ScriptLanguage,
    [string[]]$Ignore,
    [switch]$UpdateList,
    [switch]$Cleanup,
    [switch]$RestoreSystem,
    [switch]$Steps,
    [switch]$RecommendedExtras,
    [switch]$Language,
    [switch]$Plugins,
    [switch]$Renderer,
    [switch]$RendererPlugins,
    [string]$UnpackTo,
    [string[]]$Uninstall,
    [switch]$Help,
    [Parameter(ValueFromRemainingArguments = $true)]
    [string[]]$Unknown
)

# Everything runs in its own scope, so "irm <url> | iex" leaves no functions or changed settings in
# the user's session. Only variables named like the options above are reset.
$global:LASTEXITCODE = & {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param([switch]$FromMenu)    # the menu starts this block again, with the chosen option set
    $Body = $MyInvocation.MyCommand.ScriptBlock

    # Address of the folder that this script and archolos-plugins.json are hosted in, without a slash at
    # the end. For GitHub, use raw.githubusercontent.com. Empty: not hosted yet.
    $BaseUrl = 'https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting'
    $ScriptUrl = if ($BaseUrl) { "$BaseUrl/ArcholosTroubleshooting.ps1" }    # for the hints of a remote run

    # Findings to leave out of the report, both MISSING and UNEXPECTED. -Cleanup skips them too.
    # -Ignore adds to this list. One quoted path per line, relative to the game directory, as the report prints it.
    # Case is ignored. * and ? are wildcards, and * also matches subfolders.
    $IgnoredWarnings = @(
        # This script and its files, only when they are directly in the game directory
        'ArcholosTroubleshooting.ps1'
        'ArcholosTroubleshooting.log'
        'archolos-files.txt'
        'archolos-plugins.json'
        'archolos-troubleshooting.json'
        'archolos-texts\*'
        'README.md'
        # Saved games: keep this entry, or -Cleanup will move your saves
        'saves*\*'
        # Named in Steam's launch options but not part of the depots
        'System\TheChroniclesOfMyrtana.ini'
        # Your settings for the DirectX 11 renderer. They stay when it is removed, for the next installation
        'System\GD3D11\UserSettings.ini'
        # Archives
        '*.zip'
        '*.7z'
        '*.rar'
        '*.tar'
        '*.gz'
        '*.tgz'
        '*.bz2'
        '*.xz'
    )

    # Files that appear when the game runs. They are counted but not reported as a problem, and
    # -Cleanup moves them out too, because the game creates them again.
    $GeneratedFiles = @(
        'Data\$Templates$\*'    # plugins unpacked by Union
        '*.log'
        '*.rpt'
        'System\Log.txt'
        'System\MSSSOFT.M3D'
        'System\Autorun\desktop.ini'
    )

    # Languages of the game: Steam's name, the depot with the files, and the branches that had files
    # on $LanguagesDate. -Language asks Steam for the current state and uses this if that fails.
    $LanguagesDate = '2026-12-22'
    $Languages = @(
        @('polish', 'Polish', '1467452', 'public crowdin v1.2.11'),
        @('english', 'English', '1467453', 'public crowdin v1.2.11'),
        @('german', 'German', '1467456', 'public crowdin v1.2.11'),
        @('czech', 'Czech', '1467457', 'public crowdin v1.2.11'),
        @('hungarian', 'Hungarian', '1495952', 'public crowdin v1.2.11'),
        @('spanish', 'Spanish', '1467454', 'crowdin v1.2.11'),
        @('italian', 'Italian', '1467458', 'crowdin v1.2.11'),
        @('russian', 'Russian', '1467459', 'crowdin v1.2.11'),
        @('ukrainian', 'Ukrainian', '1495953', 'crowdin v1.2.11'),
        @('latam', 'Latin American Spanish', '1495951', 'v1.2.11'),
        @('french', 'French', '1495954', '')
    ) | ForEach-Object {
        [PSCustomObject]@{ Id = $_[0]; Name = $_[1]; Depot = $_[2]; Branches = @($_[3].Split(' ') | Where-Object { $_ }) }
    }

    # Languages of this script. The texts are in $TextFolder next to it, as <Id>.json. English is in the
    # script itself. It is also used for texts that a file does not have.
    $TextFolder = 'archolos-texts'
    $ScriptLanguages = @(
        [PSCustomObject]@{ Id = 'en'; Name = 'English'; OwnName = 'English' }
        [PSCustomObject]@{ Id = 'pl'; Name = 'Polish'; OwnName = 'Polski' }
        [PSCustomObject]@{ Id = 'de'; Name = 'German'; OwnName = 'Deutsch' }
    )
    $SteamInfoUrl = 'https://api.steamcmd.net/v1/info/1467450'

    # The list of Union plugins. It is kept next to this script, so that players do not load the
    # Sefaris page. notes\scripts\update-plugins.ps1 updates it. Plugins with "recommended": true are
    # listed last, next to the question. Use it only for plugins that were tested with Archolos.
    $PluginFile = 'archolos-plugins.json'

    # The DirectX 11 renderer. Always the latest release, and only what is in its zip.
    $RendererName = 'GD3D11-RB'
    $RendererUrl = 'https://api.github.com/repos/Rebrond/GD3D11-RB/releases/latest'

    # All versions of the Visual C++ runtime in one package. -Steps can start it with admin rights, so it
    # is fixed to one version by the SHA-256 that its author and GitHub give. Change all three together.
    $RuntimeUrl = 'https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0'
    $RuntimeFile = 'VisualCppRedist_AIO_x86_x64.exe'
    $RuntimeSha256 = '1990ebb978d80b7a2abdd76fa6562f5969e39b775dc4a846ca9398a354d27b6b'

    # What the Union installer puts into the game. Archolos has its own files with all of these names,
    # so only their content shows whether someone installed Union over them.
    $UnionFiles = 'Data\Union.vdf', 'System\msvcp100.dll', 'System\msvcr100.dll', 'System\Shw32.dll',
        'System\stdhost.exe', 'System\Union.patch', 'System\Vdfs32g.dll'

    # The game's program files, which -Steps offers to exclude in Windows Defender instead of the whole
    # folder. The plugins are part of Archolos: the game unpacks them to Data\$Templates$ when it starts. In
    # System they count only if Steam installed them there.
    $ExcludedFiles = 'System\Gothic2.exe', 'System\KmLib.dll'
    $ExcludedPlugins = 'GOTHICENGINEIMPROVELOADSPEED.DLL', 'ZCREDITS.DLL', 'ZLOCALIZEDLOGENTRIES.DLL', 'ZVIDEOSUBTITLES.DLL'

    # The only places files are downloaded from. A download that is redirected elsewhere is refused.
    $DownloadSources = @(
        'https://storage.sefaris.eu/'
        'https://github.com/'
        'https://objects.githubusercontent.com/'            # where GitHub keeps release files
        'https://release-assets.githubusercontent.com/'
    )

    # The menu: option and text. Hints refer to the items by their position. Keep the first menu this short,
    # everything else goes into the second one. RestoreSystem is only shown if there is a system.zip, so it
    # has to be the last one.
    $MenuItems = [ordered]@{
        Check             = 'Check the game files'
        Cleanup           = 'Move unexpected files out of the game folder'
        Steps             = "Recommended setup from the game's authors, step by step"
        RecommendedExtras = "HRY's recommended extras: plugins and DirectX 11 renderer"
        More              = 'More options: languages, other plugins, uninstall'
    }
    $MoreItems = [ordered]@{
        Language        = 'Languages of the game, and how to switch'
        Plugins         = 'Install or update Union plugins'
        Renderer        = 'Install or update the DirectX 11 renderer'
        RendererPlugins = 'Install or update the DirectX 11 renderer, and choose from its optional plugins'
        Uninstall       = 'Remove plugins or the renderer'
        GameDir         = 'Choose another game folder'
        ScriptLanguage  = 'Language of this script'
        RestoreSystem   = 'Restore the System folder from your system.zip'
    }

    $HelpText = @'
Troubleshooting script for the Steam version of The Chronicles Of Myrtana: Archolos.

Without options, compares the game directory with the list of files it should have, then shows a
menu with everything else. The check changes nothing, and it only compares names, not file
contents. If the list is missing or was made for another game version or language, the script
offers to build a matching one first. There is no menu if the input or output is redirected.

-Cleanup          Also moves every UNEXPECTED file out of the game directory, and the files the
                  game creates when it runs. Exceptions stay where they are.
-RestoreSystem    Before the check, unpacks the top-level System folder of system.zip, found
                  in the game directory, over the current one. Files not in the zip are kept.
                  Without a system.zip, the check in the menu offers to make one.
-WhatIf           Together with the options above: shows what they would do without doing it.
-Ignore <paths>   Exceptions: files that are not reported and not moved. Separate them with
                  commas and write them as in the report. * and ? are wildcards, and * also
                  matches subfolders. Saves and archives are always exceptions. The full list is
                  $IgnoredWarnings, near the top of the script.
-Steps            The recommended setup from the game's authors, step by step. It says what it finds
                  on this PC and offers to help. It changes nothing without a yes. The Windows
                  Defender exclusions and the Visual C++ runtime need admin rights. The authors
                  recommend a full reinstall, which you do yourself in Steam. As an alternative, the
                  script moves files that are not from Steam to the backup folder and lets Steam
                  verify the rest.
-RecommendedExtras [all]
                  Installs or updates what HRY recommends for playing: the recommended Union plugins
                  and the DirectX 11 renderer. They are not from the game's authors. Shows the list
                  and asks for all, only the plugins or only the renderer. "all" skips the question.
-Language [name]  Shows which languages Steam has on which branch, and how to switch. Without a
                  name, shows the list and asks. Needs internet for current data.
-Plugins [names]  Installs or updates Union plugins from sefaris.eu, in Data\Plugins. Separate
                  several names with commas. Without a name, shows a list to pick from, with the
                  recommended ones at the end. The others were not tested with Archolos.
                  "recommended" or "rec" stands for all recommended ones.
-Renderer         Installs or updates the DirectX 11 renderer GD3D11-RB, latest release, without its
                  optional plugins. Asks first. Add "none" to skip the question.
-RendererPlugins  The same, and lets you choose from the optional plugins. To skip the questions, add
                  their names or "all".
-UnpackTo <path>  Together with -Renderer: only unpacks the renderer to a new folder in this one.
                  The game is not changed.
-Uninstall <name> Removes extras that this script installed and puts back the files they replaced.
                  Separate several names with commas, or use "all".
-UpdateList       Rebuilds the list without asking or checking, from the depot manifests that
                  Steam cached for the installed version and language.
-GameDir <path>   Game directory. Default: the folder this script is in or the current folder,
                  if the game is there, else the Steam install.
-SteamDir <path>  Steam directory, if it is not found automatically.
-ListFile <path>  List to use instead of archolos-files.txt in the data folder.
-LogFile <path>   Log to use instead of ArcholosTroubleshooting.log in the data folder.
-ScriptLanguage <name>
                  Language of this script: Polish, English or German. Default: the language the game
                  has in Steam, else the one of Windows. Before the menu, the script asks for it. This
                  help, the log and errors in the use of options are always in English.
-Help             Shows this text.

The data folder is the one this script is in. When the script is run from a web address, it is
%LOCALAPPDATA%\ArcholosTroubleshooting.

No file is deleted: moved and overwritten files go to a dated folder in
"<game directory>_removed", next to the game directory. Folders that -Cleanup empties are
removed.

Exit codes: 0 = clean, 1 = missing or unexpected files remain, 2 = an error stopped the script.
After the menu, it is the code of the last thing that was run.

Examples:
    .\ArcholosTroubleshooting.ps1
    .\ArcholosTroubleshooting.ps1 -Cleanup -RestoreSystem -WhatIf
    .\ArcholosTroubleshooting.ps1 -Cleanup -RestoreSystem
    .\ArcholosTroubleshooting.ps1 -Cleanup -Ignore 'Data\Plugins\*', 'System\GD3D11\*'
    .\ArcholosTroubleshooting.ps1 -RecommendedExtras
    .\ArcholosTroubleshooting.ps1 -Language Spanish
    .\ArcholosTroubleshooting.ps1 -Plugins recommended
    .\ArcholosTroubleshooting.ps1 -Plugins zUtilities, Union_QuickLoot
    .\ArcholosTroubleshooting.ps1 -Renderer
    .\ArcholosTroubleshooting.ps1 -GameDir 'D:\SteamLibrary\steamapps\common\TheChroniclesOfMyrtana'
'@

    $ErrorActionPreference = 'Stop'
    Set-StrictMode -Off    # a remote run would take it over from the user's session
    $AppId = '1467450'
    $InstallDirName = 'TheChroniclesOfMyrtana'
    # Files that Archolos has and Gothic II does not. Two, so one missing file doesn't hide the game.
    $GameMarkers = 'Data\KM_Scripts.mod', 'System\KmLib.dll'
    $DataDir = if ($PSScriptRoot) { $PSScriptRoot } else { Join-Path $env:LOCALAPPDATA 'ArcholosTroubleshooting' }
    $LogState = @{ Failed = $false }
    $FileCount = @{ Unexpected = 0 }    # of the last check
    if (-not $FromMenu) {
        # Shared with the menu
        $Asked = @{}    # game folders for which Save-SystemDir has asked
        # Texts: English text and translation. English: the other way round, with the values filled in.
        $Speech = @{ Texts = New-Object Collections.Hashtable; English = New-Object Collections.Hashtable }
    }
    $ExcludedText = 'OK: Excluded in Windows Defender: '    # in the log, followed by the path

    # ---- Language of this script ----

    # Returns the text in the player's language, with the values in place of {0}, {1} and so on. Spaces at
    # the start stay. Everything that a player can see has to go through this. English on purpose: the help,
    # errors in the use of options, details about damaged files, and lines that are only in the log.
    # The self-test looks for T '...' in this file, so give the text as it is and not in a variable.
    function T([string]$Text) {
        $key = $Text.TrimStart(' ')
        $english = $key
        $local = [string]$Speech.Texts[$key]
        if (-not $local) { $local = $key }
        if ($args.Count) {
            $english = $key -f @($args | ForEach-Object { Get-English "$_" })
            try { $local = $local -f $args } catch { $local = $english }
        }
        $Speech.English[$local] = $english
        return $Text.Substring(0, $Text.Length - $key.Length) + $local
    }

    # Returns the English version of a text from T. The log is in English, so that others can help with it,
    # and so that Get-SeenExclusion finds its lines. Spaces and a number like "1. " may come before the
    # text. Texts that are not from T stay as they are.
    function Get-English([string]$Text) {
        foreach ($start in '', '^ +', '^ *\d+\. ') {
            $rest = $Text -replace $start
            if ($Speech.English.ContainsKey($rest)) { return $Text.Substring(0, $Text.Length - $rest.Length) + $Speech.English[$rest] }
        }
        return $Text
    }

    # Changes to one of the $ScriptLanguages. A file next to this script fits its version, so it is
    # preferred to the hosted one.
    function Set-ScriptLanguage($Lang) {
        Add-LogLine "Language of this script: $($Lang.Name)"
        $Speech.Lang = $Lang
        $Speech.Texts = New-Object Collections.Hashtable
        if ($Lang.Id -eq 'en') { return }
        $file = "$TextFolder/$($Lang.Id).json"
        try {
            $path = if ($PSScriptRoot) { Join-Path $PSScriptRoot $file }
            if ($path -and (Test-Path -LiteralPath $path)) { $json = [IO.File]::ReadAllText($path) }
            elseif ($BaseUrl) {
                # Decoded here, because PowerShell takes UTF-8 for something else if the server does not name it
                $json = [Text.Encoding]::UTF8.GetString((Invoke-Web { Invoke-WebRequest -Uri "$BaseUrl/$file" -UseBasicParsing -TimeoutSec 20 }).RawContentStream.ToArray())
            }
            else { throw "$($file.Replace('/', '\')) is not next to the script." }
            foreach ($text in ($json | ConvertFrom-Json).texts.PSObject.Properties) { $Speech.Texts[$text.Name] = $text.Value }
        }
        catch { Write-LogWarning "No $($Lang.Name) texts, so everything is in English. $($_.Exception.Message)" }
    }

    # Guesses the player's language. Returns the Lang, and the Reason for the menu.
    function Get-LanguageGuess {
        $dir = try { Resolve-GameDir } catch { }
        $name = (Get-SteamChoice $dir).Language
        $lang = $ScriptLanguages | Where-Object { $_.Name -eq $name }
        if ($lang) { return @{ Lang = $lang; Reason = 'recommended, because your game is in this language' } }
        $id = (Get-UICulture).TwoLetterISOLanguageName
        $lang = $ScriptLanguages | Where-Object { $_.Id -eq $id }
        if ($lang) { return @{ Lang = $lang; Reason = 'recommended, because your Windows is in this language' } }
        return @{ Lang = $ScriptLanguages[0] }
    }

    # Lets the player pick the language of this script. The current one comes first, and Enter keeps it.
    function Select-ScriptLanguage([string]$Reason) {
        $list = @($Speech.Lang) + @($ScriptLanguages | Where-Object { $_.Id -ne $Speech.Lang.Id })
        Write-Host "`n$(T 'Language of this script'):"
        for ($i = 0; $i -lt $list.Count; $i++) {
            Write-Host "  $($i + 1). $($list[$i].OwnName)$(if ($Reason -and $i -eq 0) { " ($(T $Reason))" })"
        }
        $number = Read-Choice (T 'Number, or Enter for 1') $list.Count
        if ($number -gt 1) { Set-ScriptLanguage $list[$number - 1] }
    }

    # Adds a line to the log, in English. A log that can't be written gives one warning and doesn't stop the run.
    function Add-LogLine([string]$Text) {
        if ($LogState.Failed) { return }
        try { [IO.File]::AppendAllText($LogFile, "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $(Get-English $Text)`r`n") }
        catch {
            $LogState.Failed = $true
            Write-Warning (T 'Could not write the log: {0}' $_.Exception.Message)
        }
    }

    # Shows a line on screen and adds it to the log.
    function Write-Log([string]$Text, [ConsoleColor]$ForegroundColor) {
        if ($PSBoundParameters.ContainsKey('ForegroundColor')) { Write-Host $Text -ForegroundColor $ForegroundColor }
        else { Write-Host $Text }
        if ($Text) { Add-LogLine $Text }
    }

    function Write-LogWarning([string]$Text) {
        Write-Warning $Text
        Add-LogLine "WARNING: $(Get-English $Text)"
    }

    # Returns the command that runs this script again with the given options. The paths and exceptions
    # of this run are repeated, so the next run can't act on another folder or move an exception.
    function Get-RunCommand([string]$Options) {
        $command = if ($PSCommandPath) { "& $(ConvertTo-Quoted $PSCommandPath)" }
        elseif ($ScriptUrl) { "& ([scriptblock]::Create((irm $ScriptUrl)))" }
        else { T 'Run the script again with these options:' }
        foreach ($name in 'GameDir', 'SteamDir', 'ListFile', 'LogFile', 'ScriptLanguage') {
            if ($Given[$name]) { $Options += " -$name $(ConvertTo-Quoted $Given[$name])" }
        }
        if ($Ignore) { $Options += ' -Ignore ' + (($Ignore | ForEach-Object { ConvertTo-Quoted $_ }) -join ', ') }
        return "$command $Options"
    }

    # PowerShell also accepts curly quotes as quotes, so replacing ' alone is not enough
    function ConvertTo-Quoted([string]$Text) { return "'" + [Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent($Text) + "'" }

    # Opens a page in Steam or in Windows Security. Or starts a program with admin rights, for which Windows
    # asks the user, then waits and returns the exit code. Nothing else in this script may start a program:
    # the self-test replaces this function.
    function Start-Program([string]$File, [string]$Arguments, [switch]$Admin) {
        if (-not $Admin) { Start-Process $File; return }
        try { return (Start-Process $File $Arguments -Verb RunAs -Wait -PassThru).ExitCode }
        catch { throw (T 'It was not started with admin rights: {0}' $_.Exception.Message) }
    }

    # Points to another option: its numbers if there is a menu, else the command. The text ends before "run:".
    function Write-Hint([string]$Text, [string]$Option) {
        if ($Menu) {
            $name = $Option.Split(' ')[0]
            $number = [array]::IndexOf(@($MenuItems.Keys), $(if ($MoreItems.Contains($name)) { 'More' } else { $name })) + 1
            if ($MoreItems.Contains($name)) { Write-Log (T '{0} choose {1} in the menu, then {2}.' $Text $number ([array]::IndexOf(@($MoreItems.Keys), $name) + 1)) -ForegroundColor Cyan }
            else { Write-Log (T '{0} choose {1} in the menu.' $Text $number) -ForegroundColor Cyan }
            return
        }
        Write-Log (T '{0} run:' $Text)
        Write-Log "    $(Get-RunCommand "-$Option")" -ForegroundColor Cyan
    }

    function Get-SteamDir {
        if ($SteamDir) { return $SteamDir }
        $key = Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
        if (-not $key.SteamPath) { throw (T 'Steam was not found in the registry. Pass -SteamDir.') }
        return $key.SteamPath.Replace('/', '\')
    }

    # Returns the folders in which Steam installs games.
    function Get-SteamLibrary {
        $steam = Get-SteamDir
        $vdf = Join-Path $steam 'steamapps\libraryfolders.vdf'
        $text = if (Test-Path -LiteralPath $vdf) { Get-Content -LiteralPath $vdf -Raw -Encoding UTF8 } else { '' }
        $libraries = @([regex]::Matches($text, '"path"\s+"([^"]+)"') | ForEach-Object { $_.Groups[1].Value.Replace('\\', '\').TrimEnd('\') })
        if ($steam.TrimEnd('\') -notin $libraries) { $libraries += $steam.TrimEnd('\') }
        return $libraries
    }

    function Find-GameDir {
        foreach ($dir in $PSScriptRoot, (Get-Location -PSProvider FileSystem).ProviderPath) {
            if (-not $dir) { continue }
            foreach ($marker in $GameMarkers) {
                if (Test-Path -LiteralPath (Join-Path $dir $marker)) { return $dir }
            }
        }
        foreach ($library in (Get-SteamLibrary)) {
            if (Test-Path -LiteralPath "$library\steamapps\appmanifest_$AppId.acf") {
                return "$library\steamapps\common\$InstallDirName"
            }
        }
        if ($Menu) { throw (T 'Archolos was not found in any Steam library. Choose the game folder in the menu, under More options.') }
        throw (T 'Archolos was not found in any Steam library. Pass -GameDir.')
    }

    # Returns the full path of the game directory. It has to exist.
    function Resolve-GameDir {
        $dir = if ($GameDir) { $PSCmdlet.GetUnresolvedProviderPathFromPSPath($GameDir) } else { Find-GameDir }
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) { throw (T 'Game directory not found: {0}' $dir) }
        return (Get-Item -LiteralPath $dir -Force).FullName.TrimEnd('\')
    }

    # Returns the text of Steam's file about the installed game, or nothing if there is none.
    function Read-SteamAppFile([string]$Dir) {
        if (-not $Dir) { return }
        $steamapps = Split-Path (Split-Path $Dir -Parent) -Parent
        if (-not $steamapps) { return }
        $acf = Join-Path $steamapps "appmanifest_$AppId.acf"
        if (Test-Path -LiteralPath $acf) { Get-Content -LiteralPath $acf -Raw -Encoding UTF8 }
    }

    # Returns the depots Steam has installed. Size is empty if the file doesn't give one.
    function Get-InstalledDepot([string]$Dir) {
        $pattern = '"(\d+)"\s*\{\s*"manifest"\s+"(\d+)"(?:\s*"size"\s+"(\d+)")?'
        foreach ($m in [regex]::Matches("$(Read-SteamAppFile $Dir)", $pattern)) {
            [PSCustomObject]@{ Id = $m.Groups[1].Value; Manifest = $m.Groups[2].Value; Size = $m.Groups[3].Value }
        }
    }

    # Returns "<depot>_<manifest>" for each depot Steam has installed.
    function Get-InstalledManifest([string]$Dir) {
        Get-InstalledDepot $Dir | ForEach-Object { "$($_.Id)_$($_.Manifest)" } | Sort-Object
    }

    # Returns the language and branch the game is set to in Steam. Language is empty if unknown.
    function Get-SteamChoice([string]$Dir) {
        $choice = [PSCustomObject]@{ Language = ''; Branch = 'public' }
        if ("$(Read-SteamAppFile $Dir)" -match '(?s)"UserConfig"\s*\{(.*?)\}') {
            $config = $Matches[1]
            if ($config -match '"language"\s+"([^"]+)"') { $choice.Language = $Matches[1].ToLower() }
            if ($config -match '"BetaKey"\s+"([^"]+)"') { $choice.Branch = $Matches[1] }
        }
        if (-not $choice.Language) {
            $depots = @(Get-InstalledDepot $Dir | Where-Object { $_.Size -ne '0' } | ForEach-Object { $_.Id })
            $choice.Language = [string]($Languages | Where-Object { $_.Depot -in $depots } | Select-Object -First 1).Id
        }
        return $choice
    }

    function Get-BranchName([string]$Branch) {
        if ($Branch -eq 'public') { return T 'base branch' }
        return T '"{0}" branch' $Branch
    }

    # Returns the language Steam is set to and whether the installed game has files for it, or nothing
    # if the language is unknown. Works offline.
    function Get-LanguageState {
        $choice = Get-SteamChoice $GameDir
        $lang = $Languages | Where-Object { $_.Id -eq $choice.Language }
        if (-not $lang) { return }
        $depot = Get-InstalledDepot $GameDir | Where-Object { $_.Id -eq $lang.Depot -and $_.Size -ne '0' }
        return [PSCustomObject]@{ Name = T $lang.Name; Branch = Get-BranchName $choice.Branch; HasFiles = [bool]$depot }
    }

    function Show-LanguageWarning {
        $state = Get-LanguageState
        if (-not $state -or $state.HasFiles) { return }
        Write-LogWarning (T 'Steam is set to {0}, but the {1} has no files for it.' $state.Name $state.Branch)
        Write-Hint (T 'For the ways to fix this,') 'Language'
    }

    # Runs a web request. If Windows does not pick the TLS version by itself, only TLS 1.2 is allowed: old
    # settings may leave it out, or allow versions that are no longer safe.
    function Invoke-Web([scriptblock]$Request) {
        $ProgressPreference = 'SilentlyContinue'    # the progress bar makes downloads very slow
        $protocol = [Net.ServicePointManager]::SecurityProtocol
        try {
            # 0 means that Windows picks by itself
            if ([int]$protocol -ne 0) { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 }
            return & $Request
        }
        catch [Net.WebException] {
            if ($_.Exception.Status -notin 'ConnectFailure', 'NameResolutionFailure', 'Timeout') { throw }
            throw (T '{0}. Check your connection, and whether a firewall blocks PowerShell.' ($_.Exception.Message.TrimEnd('.')))
        }
        finally { [Net.ServicePointManager]::SecurityProtocol = $protocol }
    }

    function Get-WebJson([string]$Url) {
        Invoke-Web { Invoke-RestMethod -Uri $Url -UseBasicParsing -TimeoutSec 20 }
    }

    function Assert-DownloadSource([string]$Url) {
        foreach ($source in $DownloadSources) {
            if (([Uri]$Url).AbsoluteUri.StartsWith($source, [StringComparison]::OrdinalIgnoreCase)) { return }
        }
        throw (T 'Refused to download from an unknown address: {0}' $Url)
    }

    # Downloads a file to the temporary download folder and returns its path. Checks that it is
    # complete, where it came from and, if given, its SHA-256.
    function Save-WebFile([string]$Url, [string]$FileName, [string]$Sha256) {
        Assert-DownloadSource $Url
        $path = Join-Path $DownloadDir ([IO.Path]::GetFileName($FileName))
        [void][IO.Directory]::CreateDirectory($DownloadDir)
        try { $response = (Invoke-Web { Invoke-WebRequest -Uri $Url -OutFile $path -PassThru -UseBasicParsing -TimeoutSec 120 }).BaseResponse }
        catch { throw (T 'Could not download {0}: {1}' $Url $_.Exception.Message) }
        Assert-DownloadSource $response.ResponseUri.AbsoluteUri
        if ($response.ContentLength -ge 0 -and (Get-Item -LiteralPath $path).Length -ne $response.ContentLength) {
            throw (T 'The download is incomplete: {0}' $Url)
        }
        if ($Sha256) { Assert-Sha256 $path $Sha256 $Url }
        return $path
    }

    function Assert-Sha256([string]$Path, [string]$Sha256, [string]$Url) {
        if ((Get-Sha256 $Path) -ne $Sha256) { throw (T 'The download is damaged or was changed (its SHA-256 does not match): {0}' $Url) }
    }

    # Get-FileHash returns nothing with -WhatIf
    function Get-Sha([string]$Path, [string]$Algorithm) {
        $sha = [Security.Cryptography.HashAlgorithm]::Create($Algorithm)
        $stream = [IO.File]::OpenRead($Path)
        try { return [BitConverter]::ToString($sha.ComputeHash($stream)).Replace('-', '') }
        finally { $stream.Dispose(); $sha.Dispose() }
    }

    function Get-Sha256([string]$Path) { Get-Sha $Path 'SHA256' }

    # Gothic archives have a 256 byte comment, then this signature. An error page does not.
    function Assert-Vdf([string]$Path) {
        $bytes = New-Object byte[] 268
        $stream = [IO.File]::OpenRead($Path)
        try { $count = $stream.Read($bytes, 0, 268) } finally { $stream.Dispose() }
        if ($count -lt 268 -or [Text.Encoding]::ASCII.GetString($bytes, 256, 12) -ne 'PSVDSC_V2.00') {
            throw "Not a Gothic .vdf file: $([IO.Path]::GetFileName($Path))"
        }
    }

    # Returns the DLLs in a Gothic archive: Name, Offset and Size. The table of contents has 80 bytes per
    # file: 64 for the name, padded with spaces, then the offset, the size and two more numbers.
    function Read-VdfDll([string]$Path) {
        $reader = New-Object IO.BinaryReader([IO.File]::OpenRead($Path))
        try {
            $length = $reader.BaseStream.Length
            if ($length -lt 296) { throw 'The archive is too short.' }
            $reader.BaseStream.Position = 272
            $size = [int64]$reader.ReadUInt32() * 80
            $reader.BaseStream.Position = 288
            $start = [int64]$reader.ReadUInt32()
            if ($start + $size -gt $length) { throw 'The archive is damaged.' }
            $reader.BaseStream.Position = $start
            $table = $reader.ReadBytes([int]$size)
            # Without the limit of 60, a damaged archive can keep this busy for hours
            foreach ($m in [regex]::Matches([Text.Encoding]::GetEncoding(28591).GetString($table), '(?i)[a-z0-9_.$-]{1,60}\.dll(?=[ \0])')) {
                if ($m.Index % 80) { continue }
                [PSCustomObject]@{ Name = $m.Value; Offset = [int64][BitConverter]::ToUInt32($table, $m.Index + 64); Size = [int64][BitConverter]::ToUInt32($table, $m.Index + 68) }
            }
        }
        finally { $reader.Dispose() }
    }

    # Compares an unpacked DLL with the one in the archive. Returns "original", "changed", or "not checked"
    # if the archive does not have it as plain data. Union can also make compressed archives.
    function Compare-ArchiveDll([string]$Path, [string]$Archive) {
        $entry = Read-VdfDll $Archive | Where-Object { $_.Name -eq [IO.Path]::GetFileName($Path) } | Select-Object -First 1
        $reader = New-Object IO.BinaryReader([IO.File]::OpenRead($Archive))
        try {
            if (-not $entry -or $entry.Size -lt 2 -or $entry.Offset + $entry.Size -gt $reader.BaseStream.Length) { return 'not checked' }
            $reader.BaseStream.Position = $entry.Offset
            $bytes = $reader.ReadBytes([int]$entry.Size)
        }
        finally { $reader.Dispose() }
        if ($bytes[0] -ne 77 -or $bytes[1] -ne 90) { return 'not checked' }    # every DLL starts with MZ
        if ([Convert]::ToBase64String($bytes) -ceq [Convert]::ToBase64String([IO.File]::ReadAllBytes($Path))) { return 'original' }
        return 'changed'
    }

    # ---- Extras: plugins and the renderer, recorded in a file in the game directory ----

    function Get-ExtrasPath { Join-Path $GameDir 'archolos-troubleshooting.json' }

    # Returns the cleaned up relative path. Extras may only have files in these two folders.
    function Resolve-ExtraPath([string]$RelativePath) {
        $full = [IO.Path]::GetFullPath((Join-Path $GameDir $RelativePath))
        foreach ($folder in 'Data\Plugins', 'System') {
            if ($full.StartsWith("$GameDir\$folder\", [StringComparison]::OrdinalIgnoreCase)) { return $full.Substring($GameDir.Length + 1) }
        }
        throw "a file is outside Data\Plugins and System: $RelativePath"
    }

    # Returns the installed extras: Name, Source, Version, Installed, Files (Path, Sha256, Original).
    # Original is the backup of the file that was replaced, relative to "<game directory>_removed".
    function Get-Extra {
        $path = Get-ExtrasPath
        if (-not (Test-Path -LiteralPath $path)) { return }
        try {
            $extras = @((Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json).extras)
            foreach ($extra in $extras) {
                if (-not $extra.Name -or -not $extra.Files) { throw 'an entry is incomplete' }
                foreach ($file in $extra.Files) {
                    [void](Resolve-ExtraPath $file.Path)
                    if ("$($file.Original)" -split '[\\/]' -contains '..') { throw "a backup is outside the backup folder: $($file.Original)" }
                }
            }
        }
        # Going on without it would make cleanup move the extras out
        catch { throw (T '{0} is damaged ({1}). It lists the extras this script installed. Delete it to continue without them.' $path $_.Exception.Message) }
        return $extras
    }

    function Save-Extra($Extras) {
        $path = Get-ExtrasPath
        $Extras = @($Extras | Where-Object { $_ })
        if ($Extras.Count -eq 0) {
            if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Force }
            return
        }
        # Written next to it first, so a crash can't leave half a file
        try {
            [IO.File]::WriteAllText("$path.new", (ConvertTo-Json @{ version = 1; extras = $Extras } -Depth 6))
            Move-Item -LiteralPath "$path.new" -Destination $path -Force
        }
        finally { if (Test-Path -LiteralPath "$path.new") { Remove-Item -LiteralPath "$path.new" -Force } }
    }

    # Returns whether the extra is installed with exactly these files.
    function Test-ExtraCurrent([string]$Name, $Items) {
        $extra = Get-Extra | Where-Object { $_.Name -eq $Name }
        if (-not $extra -or ($extra.Files | Where-Object { $_.Path -notin @($Items).Path })) { return $false }
        foreach ($item in $Items) {
            $target = Join-Path $GameDir $item.Path
            if (-not (Test-Path -LiteralPath $target)) { return $false }
            if (-not $item.Keep -and (Get-Sha256 $target) -ne (Get-Sha256 $item.Source)) { return $false }
        }
        return $true
    }

    # Installs files as one extra. Items have a Path relative to the game directory and a Source file.
    # Items with Keep are settings, which are left alone if the user has changed them.
    # Either all files are installed, or everything is put back as it was.
    function Install-Extra([string]$Name, [string]$Source, [string]$Version, $Items) {
        $Items = @($Items)
        if ($Items.Count -eq 0) { throw "$Name has no files to install." }
        foreach ($item in $Items) {
            try { $item.Path = Resolve-ExtraPath $item.Path } catch { throw (T '{0} was not installed: {1}' $Name $_.Exception.Message) }
        }
        if (@($Items.Path | Sort-Object -Unique).Count -ne $Items.Count) { throw "$Name was not installed: it has two files with the same path." }
        $extras = @(Get-Extra)
        $old = $extras | Where-Object { $_.Name -eq $Name }
        $others = @($extras | Where-Object { $_.Name -ne $Name })
        foreach ($other in $others) {
            $shared = @($other.Files | Where-Object { $_.Path -in $Items.Path })
            if ($shared) { throw (T '{0} and {1} both contain {2}. Uninstall {3} first.' $Name $other.Name ($shared[0].Path) $other.Name) }
        }
        if (-not $PSCmdlet.ShouldProcess($GameDir, "Install $Name ($($Items.Count) files)")) { return }

        $done = @()
        $files = @()
        try {
            foreach ($item in $Items) {
                $target = Join-Path $GameDir $item.Path
                $existed = Test-Path -LiteralPath $target
                $previous = $old.Files | Where-Object { $_.Path -eq $item.Path }
                $original = [string]$previous.Original
                if ($existed -and $item.Keep -and (-not $previous -or (Get-Sha256 $target) -ne $previous.Sha256)) {
                    if ($previous) { $files += $previous }
                    Write-Log (T 'Kept your settings in {0}' $item.Path)
                    continue
                }
                if ($existed) {
                    Backup-GameFile $item.Path 'replaced'
                    # On an update, the file is the old version of the extra, so the original stays the same.
                    # Unless Steam has put a game file back since then.
                    if (-not $previous -or ($original -and (Get-Sha256 $target) -ne $previous.Sha256)) {
                        $original = "$(Split-Path $BackupDir -Leaf)\replaced\$($item.Path)"
                    }
                }
                $done += [PSCustomObject]@{ Path = $item.Path; Existed = $existed }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                Copy-Item -LiteralPath $item.Source -Destination $target -Force
                $files += [PSCustomObject]@{ Path = $item.Path; Sha256 = Get-Sha256 $target; Original = $original }
            }
            # Files of the old version that the new one no longer has
            $dropped = @($old.Files | Where-Object { $_ -and $_.Path -notin $Items.Path })
            $new = [PSCustomObject]@{ Name = $Name; Source = $Source; Version = $Version; Installed = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); Files = @($files) + $dropped }
            Save-Extra ($others + $new)
        }
        catch {
            $reason = $_.Exception.Message
            $stuck = @(foreach ($file in $done) {
                    $target = Join-Path $GameDir $file.Path
                    try {
                        if ($file.Existed) { Copy-Item -LiteralPath (Join-Path "$BackupDir\replaced" $file.Path) -Destination $target -Force }
                        else {
                            if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
                            Remove-EmptyDir ([IO.Path]::GetDirectoryName($target))
                        }
                    }
                    catch { $file.Path }
                })
            if ($stuck) { throw (T '{0} was not installed: {1} These files could not be put back, so run the check again: {2}' $Name $reason ($stuck -join ', ')) }
            throw (T '{0} was not installed, and the game is as it was before: {1}' $Name $reason)
        }
        foreach ($file in $files) { Add-LogLine "INSTALLED  $($file.Path)" }
        if ($dropped) {
            Remove-ExtraFile $dropped | Out-Null
            $new.Files = @($files)
            Save-Extra ($others + $new)
        }
        Write-Log (T 'Installed {0} ({1} files)' $Name $files.Count) -ForegroundColor Green
    }

    # Moves files of an extra to the backup folder and puts replaced game files back.
    # Returns the files that could not be removed.
    function Remove-ExtraFile($Files) {
        foreach ($file in $Files) {
            $target = Join-Path $GameDir $file.Path
            try {
                if (Test-Path -LiteralPath $target) {
                    # After a game update, the backup would be older than this file
                    if ($file.Original -and (Get-Sha256 $target) -ne $file.Sha256) {
                        Write-Log (T 'Kept {0}, because Steam or someone else replaced it after the installation.' $file.Path)
                        continue
                    }
                    Backup-GameFile $file.Path 'uninstalled' -Move
                    Add-LogLine "REMOVED    $($file.Path)"
                }
                if ($file.Original) {
                    $backup = Join-Path "${GameDir}_removed" $file.Original
                    if (Test-Path -LiteralPath $backup) {
                        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                        Copy-Item -LiteralPath $backup -Destination $target -Force
                        Add-LogLine "RESTORED   $($file.Path)"
                    }
                    else { Write-LogWarning (T 'The backup of {0} is gone. To get the file back, run ''Verify integrity of game files'' in Steam.' $file.Path) }
                }
                Remove-EmptyDir ([IO.Path]::GetDirectoryName($target))
            }
            catch {
                Write-LogWarning (T 'Could not remove {0}: {1}' $file.Path $_.Exception.Message)
                $file
            }
        }
    }

    # The name "all" means every extra. "?" shows the list and asks, which is what the menu uses.
    function Uninstall-Extra([string[]]$Names) {
        $extras = @(Get-Extra)
        if ($extras.Count -eq 0) { throw (T 'This script has not installed any extras in this game directory.') }
        if ($Names -contains '?') {
            for ($i = 0; $i -lt $extras.Count; $i++) { Write-Host ('{0,3}. {1}' -f ($i + 1), $extras[$i].Name) }
            $answer = "$(Read-Answer (T 'Numbers or names to remove, separated by commas, or "all". Enter = none'))".Trim()
            $Names = @(if ($answer -eq 'all') { 'all' } else { Resolve-Name $answer $extras.Name })
            if (-not $Names) { Write-Log (T 'Nothing was removed.'); return }
        }
        if ($Names -contains 'all') { $Names = @($extras | ForEach-Object { $_.Name }) }
        foreach ($name in $Names) {
            if ($name -notin $extras.Name) { throw (T 'Not installed: {0}. Installed: {1}' $name ($extras.Name -join ', ')) }
        }
        foreach ($name in $Names) {
            $extra = $extras | Where-Object { $_.Name -eq $name }
            if (-not $extra) { continue }    # the name was given twice
            if (-not $PSCmdlet.ShouldProcess($GameDir, "Uninstall $($extra.Name) ($(@($extra.Files).Count) files)")) { continue }
            $left = @(Remove-ExtraFile $extra.Files)
            $extra.Files = $left
            $extras = @($extras | Where-Object { $_.Files })
            Save-Extra $extras
            if ($left) { throw (T '{0} was only partly uninstalled. Files left: {1}. Close the game and try again.' $extra.Name $left.Count) }
            Write-Log (T 'Uninstalled {0}' $extra.Name) -ForegroundColor Green
        }
    }

    # Returns the plugins to choose from: Name, Url, About, Recommended. The recommended ones come first.
    # The hosted list is preferred, because the one next to a downloaded script may be old.
    function Get-CurrentPlugin {
        $data = $null
        $reason = ''
        if ($BaseUrl) { try { $data = Get-WebJson "$BaseUrl/$PluginFile" } catch { $reason = " $($_.Exception.Message)" } }
        $local = if ($PSScriptRoot) { Join-Path $PSScriptRoot $PluginFile }
        if (-not $data.plugins -and $local -and (Test-Path -LiteralPath $local)) {
            if ($BaseUrl) { Write-LogWarning (T 'Could not get the current list of plugins. Using the one next to this script.{0}' $reason) }
            $data = Get-Content -LiteralPath $local -Raw -Encoding UTF8 | ConvertFrom-Json
        }
        $list = @($data.plugins | Where-Object { $_.name -match '^[\w.-]+\z' -and $_.url } | Sort-Object { $_.recommended -ne $true }, name)
        if (-not $list) { throw (T 'Could not get the list of plugins ({0}).{1}' $PluginFile $reason) }
        Write-Log (T 'Union plugins on sefaris.eu, as of {0}' $data.updated)
        return $list
    }

    # Turns an answer such as "2, zUtilities" into names from the list.
    function Resolve-Name([string]$Words, [string[]]$List) {
        $found = @(foreach ($word in ($Words -split '[,\s]+' | Where-Object { $_ })) {
                $name = $List | Where-Object { $_ -eq ($word -replace '\.(vdf|dll)$') }
                if (-not $name -and $word -match '^\d{1,3}$' -and [int]$word -ge 1 -and [int]$word -le $List.Count) { $name = $List[[int]$word - 1] }
                if (-not $name) { throw (T 'Unknown plugin: {0}. Available: {1}' $word ($List -join ', ')) }
                $name
            })
        return $found | Select-Object -Unique
    }

    # Returns the plugins with the given names. Without names, shows the list and asks.
    function Select-Plugin([string]$Names) {
        $list = @(Get-CurrentPlugin)
        $recommended = @($list | Where-Object { $_.Recommended -eq $true } | ForEach-Object { $_.Name })
        if (-not $Names) {
            $installed = @(Get-Extra | ForEach-Object { $_.Name })
            # The recommended ones have the first numbers, but are shown last. The list is longer than the
            # screen, so that is where the player sees them.
            foreach ($i in (0..($list.Count - 1) | Sort-Object { $_ -lt $recommended.Count }, { $_ })) {
                if ($recommended -and $i -eq $recommended.Count) { Write-Host "`n$(T 'OTHER PLUGINS, not tested with Archolos:')" -ForegroundColor Yellow }
                if ($recommended -and $i -eq 0) { Write-Host "`n$(T 'RECOMMENDED by HRY, tested with Archolos:')" -ForegroundColor Green }
                $mark = if ($list[$i].Name -in $installed) { "$(T '[installed]') " }
                Write-Host ('{0,3}. {1,-31}{2}{3}' -f ($i + 1), $list[$i].Name, $mark, (T $list[$i].About))
            }
            Write-Host ''
            $Names = if ($recommended) { Read-Answer (T 'Numbers or names to install, separated by commas, or "rec" for all recommended ones. Enter = none') }
            else { Read-Answer (T 'Numbers or names to install, separated by commas. Enter = none') }
        }
        if ($recommended) { $Names = $Names -replace '(?<![\w.-])rec(ommended)?(?![\w.-])', ($recommended -join ',') }
        $picked = @(Resolve-Name $Names $list.Name)
        Add-LogLine "Plugins picked: $($picked -join ', ')"
        return $list | Where-Object { $_.Name -in $picked }
    }

    # Shows the extras that HRY recommends and asks which ones to install. "all" skips the question.
    # Returns the picked Plugins, and whether to install the Renderer.
    function Select-RecommendedExtra([string]$Text) {
        if ($Text -and $Text -ne 'all') { throw "Unknown: $Text. Use -RecommendedExtras, or -RecommendedExtras all to skip the question." }
        $list = @(Get-CurrentPlugin | Where-Object { $_.Recommended -eq $true })
        if (-not $list) { throw (T 'The list of plugins has no recommended ones.') }
        $installed = @(Get-Extra | ForEach-Object { $_.Name })

        Write-Log ''
        Write-Log (T 'HRY''s recommended extras, tested with Archolos. They are not from the game''s authors, and the game runs without them too.')
        $about = T 'DirectX 11 renderer by Rebrond. The author says that AI tools helped to make the changes'
        foreach ($item in $list + [PSCustomObject]@{ Name = $RendererName; About = $about }) {
            Write-Host ('   {0,-22}{1}{2}' -f $item.Name, $(if ($item.Name -in $installed) { "$(T '[installed]') " }), (T $item.About))
        }
        $number = 1
        if (-not $Text) {
            Write-Host ''
            Write-Host "  1. $(T 'Install or update all of them')"
            Write-Host "  2. $(T 'Only the plugins')"
            Write-Host "  3. $(T 'Only the renderer')"
            $number = Read-Choice (T 'Number, or Enter for nothing') 3
        }
        Add-LogLine "Recommended extras picked: $(('nothing', 'all', 'only the plugins', 'only the renderer')[$number])"
        return [PSCustomObject]@{ Plugins = @(if ($number -in 1, 2) { $list }); Renderer = $number -in 1, 3 }
    }

    # Returns the DLLs in the game's own archives, with the archive each one is in.
    function Get-GameDll {
        $dlls = @{}
        foreach ($file in (Get-ChildItem -LiteralPath (Join-Path $GameDir 'Data') -File | Where-Object { $_.Extension -in '.mod', '.vdf' })) {
            # An unreadable archive only means that there is no warning about it
            try { foreach ($dll in (Read-VdfDll $file.FullName)) { $dlls[$dll.Name] = $file.Name } } catch { continue }
        }
        return $dlls
    }

    function Install-Plugin($Picked) {
        Write-Log (T 'Plugins run their own code inside the game. This script checks where they come from, not what they do.')
        $gameDlls = Get-GameDll
        $failed = @()
        foreach ($plugin in $Picked) {
            try {
                $name = $plugin.Name
                $file = Save-WebFile $plugin.Url "$name.vdf"
                Assert-Vdf $file
                $dlls = @(Read-VdfDll $file | ForEach-Object { $_.Name })
                $installed = Get-Extra | Where-Object { $_.Name -eq $name }
                $item = @{ Path = "Data\Plugins\$name.vdf"; Source = $file }
                if (Test-ExtraCurrent $name $item) {
                    Write-Log (T '{0} is already installed and up to date' $name)
                    continue
                }
                # Plugins may share helper DLLs with the game, so only a full match counts
                if (-not $installed -and $dlls -and -not ($dlls | Where-Object { -not $gameDlls.ContainsKey($_) })) {
                    Write-LogWarning (T 'Archolos already includes {0}, in Data\{1}. A second copy can cause problems.' $name ($gameDlls[$dlls[0]]))
                    if (-not (Read-YesNo (T 'Install {0} anyway?' $name))) { continue }
                }
                Install-Extra $name $plugin.Url '' $item
            }
            catch {
                Write-LogWarning $_.Exception.Message
                $failed += $name
            }
        }
        if ($failed) { throw (T 'Not installed: {0}. See the reasons above.' ($failed -join ', ')) }
    }

    function Expand-ZipFile([string]$ZipPath, [string]$Folder) {
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
        [void][IO.Directory]::CreateDirectory($Folder)
        $Folder = [IO.Path]::GetFullPath($Folder)
        $zip = [IO.Compression.ZipFile]::OpenRead($ZipPath)
        try {
            foreach ($entry in $zip.Entries) {
                $name = $entry.FullName.Replace('/', '\')
                if ($name.EndsWith('\')) { continue }
                $path = [IO.Path]::GetFullPath((Join-Path $Folder $name))
                if (-not $path.StartsWith("$Folder\", [StringComparison]::OrdinalIgnoreCase)) {
                    throw "The zip has an entry that points outside its folder: $name"
                }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
                [IO.Compression.ZipFileExtensions]::ExtractToFile($entry, $path)
            }
        }
        finally { $zip.Dispose() }
    }

    # Downloads and unpacks the latest release of the renderer. Returns its Tag, Date, Page and Folder.
    function Save-Renderer {
        try { $release = Get-WebJson $RendererUrl }
        catch { throw (T 'Could not look up the latest release of {0}: {1}' $RendererName $_.Exception.Message) }
        $zips = @($release.assets | Where-Object { $_.name -like '*.zip' })
        if ($zips.Count -ne 1) { throw (T 'The latest release of {0} has {1} zip files. This script expects one.' $RendererName $zips.Count) }
        if ($zips[0].digest -notmatch '^sha256:([0-9a-f]{64})$') { throw (T 'GitHub has no checksum for the latest release of {0}, so it was not downloaded.' $RendererName) }
        $file = Save-WebFile $zips[0].browser_download_url 'renderer.zip' $Matches[1]
        $folder = Join-Path $DownloadDir 'renderer'
        Expand-ZipFile $file $folder
        return [PSCustomObject]@{
            Tag    = $release.tag_name -replace '[^\w.-]', '_'
            Date   = $release.published_at -replace 'T.*'
            Page   = $release.html_url
            Folder = $folder
        }
    }

    # Sorts the files of the unpacked zip. System: items for Install-Extra. Optional: the same for each
    # optional plugin, by name. About: the text file that describes these plugins, if there is one.
    function Get-RendererContent([string]$Folder) {
        $files = @(Get-ChildItem -LiteralPath $Folder -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($Folder.Length + 1) })
        # The zip may or may not have everything in one more folder
        $loader = $files | Where-Object { $_ -match '^(.*\\)?system\\ddraw\.dll$' } | Sort-Object Length | Select-Object -First 1
        if (-not $loader) { throw (T 'The latest release of {0} is packed in a way this script does not know. Nothing was changed. To install it by hand, use -Renderer -UnpackTo <folder>.' $RendererName) }
        $root = $loader.Substring(0, $loader.Length - 'system\ddraw.dll'.Length)

        $content = [PSCustomObject]@{ System = @(); Optional = @{}; About = '' }
        $extra = @()
        foreach ($file in $files) {
            if (-not $file.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { continue }
            $name = $file.Substring($root.Length)
            $source = Join-Path $Folder $file
            if ($name -like 'system\*') {
                $path = 'System\' + $name.Substring(7)
                $keep = $path -match '^System\\([^\\]+|GD3D11\\UserSettings)\.ini$'
                $content.System += [PSCustomObject]@{ Path = $path; Source = $source; Keep = $keep }
            }
            elseif ($name -like 'Optional Plugins\*') {
                if ($name -like '*\README_EN.txt') { $content.About = $source }
                elseif ($name -match '\\Autorun\\([^\\]+)\.dll$') { $content.Optional[$Matches[1]] = @() }
                $extra += $source
            }
        }
        # A plugin's settings file has the same name and goes into System, everything else into Autorun
        foreach ($source in $extra) {
            $plugin = [IO.Path]::GetFileNameWithoutExtension($source)
            if (-not $content.Optional.ContainsKey($plugin)) { continue }
            $keep = $source -like '*.ini'
            $target = if ($keep) { 'System' } else { 'System\Autorun' }
            $content.Optional[$plugin] += [PSCustomObject]@{ Path = "$target\$([IO.Path]::GetFileName($source))"; Source = $source; Keep = $keep }
        }
        return $content
    }

    function Write-ReadWarning([string]$Path, $ErrorRecord) {
        Write-LogWarning (T 'Could not read {0}. A program is using it, or an antivirus blocks it: {1}' $Path ($ErrorRecord.Exception.GetBaseException().Message))
    }

    # Returns the installed version of the Visual C++ runtime for 32-bit programs, or nothing.
    function Get-VcRuntime {
        foreach ($node in 'WOW6432Node\', '') {
            $key = Get-ItemProperty "HKLM:\SOFTWARE\${node}Microsoft\VisualStudio\14.0\VC\Runtimes\X86" -ErrorAction SilentlyContinue
            if ($key.Version) { return [version]$key.Version.TrimStart('v') }
        }
    }

    # Warns if these DLLs need a newer runtime than the installed one. What is "game" or "renderer".
    # Microsoft requires a runtime that is at least as new as the tools a DLL was built with. Their
    # version is in the DLL's header, 26 bytes after its "PE" mark.
    function Show-RuntimeWarning([string]$What, [string[]]$Paths) {
        $needed = [version]'14.0'
        $uses = $false
        foreach ($path in ($Paths | Where-Object { $_ -like '*.dll' })) {
            try { $bytes = [IO.File]::ReadAllBytes($path) }
            catch { Write-ReadWarning $path $_; continue }
            if ([Text.Encoding]::GetEncoding(28591).GetString($bytes).IndexOf('VCRUNTIME140', [StringComparison]::OrdinalIgnoreCase) -lt 0) { continue }
            $uses = $true
            if ($bytes.Length -lt 64) { continue }
            $header = [BitConverter]::ToInt32($bytes, 60)
            if ($header -lt 0 -or $header + 28 -gt $bytes.Length) { continue }
            $version = [version]"$($bytes[$header + 26]).$($bytes[$header + 27])"
            if ($version.Major -eq 14 -and $version -gt $needed) { $needed = $version }
        }
        if (-not $uses) { return }
        $name = if ($What -eq 'game') { T 'the game' } else { T 'the renderer' }
        $installed = Get-VcRuntime
        if (-not $installed) {
            Write-LogWarning (T 'The Microsoft Visual C++ runtime (x86) is missing, but {0} needs it.' $name)
        }
        elseif ([version]"$($installed.Major).$($installed.Minor)" -lt $needed) {
            Write-LogWarning (T 'The Microsoft Visual C++ runtime (x86) is version {0}.{1}, but {2} was built with {3}. The game may not start.' $installed.Major $installed.Minor $name $needed)
        }
        else { return }
        Write-Hint (T 'To install the current one (step 5),') 'Steps'
    }

    function Install-VcRuntime {
        Write-Log (T '   Downloading {0}' $RuntimeFile)
        $url = $RuntimeUrl.Replace('/tag/', '/download/') + "/$RuntimeFile"
        $file = Save-WebFile $url $RuntimeFile
        # Open from before the check until the installer has ended, so that no other program can replace the
        # file in between and get admin rights
        $lock = [IO.File]::Open($file, 'Open', 'Read', 'Read')
        try {
            Assert-Sha256 $file $RuntimeSha256 $url
            Write-Log (T '   Installing. This can take a few minutes.')
            $code = Start-Program $file '/y' -Admin    # shows its progress and asks nothing
        }
        finally { $lock.Dispose() }
        # The package does not document its exit codes, so look at the result instead
        Add-LogLine "$RuntimeFile ended with code $code"
        if (-not (Get-VcRuntime)) { throw (T 'The runtime (x86) is still not installed.') }
    }

    # ---- The authors' troubleshooting steps ----

    # Compares game files with Steam's own checksums. Returns the paths that are different or missing in
    # Changed, and the ones that could be compared in Known.
    function Compare-SteamFile([string[]]$Paths) {
        $result = [PSCustomObject]@{ Known = @(); Changed = @() }
        try { $cache = Join-Path (Get-SteamDir) 'depotcache' } catch { return $result }
        foreach ($manifest in (Get-InstalledManifest $GameDir)) {
            $manifestPath = Join-Path $cache "$manifest.manifest"
            if (-not (Test-Path -LiteralPath $manifestPath)) { continue }
            try { $files = @(Read-DepotManifest $manifestPath) } catch { Write-LogWarning $_.Exception.Message; continue }
            foreach ($file in $files) {
                if (-not $file.Sha1 -or $file.Path -notin $Paths) { continue }
                $local = Join-Path $GameDir $file.Path
                try { $same = (Test-Path -LiteralPath $local) -and (Get-Sha $local 'SHA1') -eq $file.Sha1 }
                catch { Write-ReadWarning $local $_; continue }
                $result.Known += $file.Path
                if (-not $same) { $result.Changed += $file.Path }
            }
        }
        return $result
    }

    # The same as -Cleanup, with the same safety checks, as a part of -Steps
    function Invoke-StepCleanup {
        if (Get-Process -Name 'Gothic2' -ErrorAction SilentlyContinue) { throw (T 'Gothic2.exe is running. Close the game and try again. Nothing was changed.') }
        $Cleanup = $true
        Confirm-FileList
        [void](Test-GameFile)
        Write-Log (T '   Backup: {0}' $BackupDir)
    }

    # Returns the exclusions this script has seen in Windows Defender: the full path, and when. They come
    # from the log, because Windows shows the list of exclusions only with admin rights.
    function Get-SeenExclusion {
        $seen = @{}
        try {
            foreach ($match in (Select-String -LiteralPath $LogFile -Pattern $ExcludedText -SimpleMatch -Encoding UTF8 -ErrorAction Stop)) {
                $seen[$match.Line.Substring($match.Line.IndexOf($ExcludedText) + $ExcludedText.Length)] = $match.Line.Substring(0, 19)
            }
        }
        catch { $seen = @{} }    # there may be no log
        return $seen
    }

    # Returns the game's program files that can be excluded in Windows Defender: Path and State.
    function Get-ExclusionFile {
        $inSystem = @($ExcludedPlugins | ForEach-Object { "System\$_" })
        $steam = Compare-SteamFile ($ExcludedFiles + $inSystem)
        $archives = try { Get-GameDll } catch { @{} }
        $paths = $ExcludedFiles + @($inSystem | Where-Object { $_ -in $steam.Known }) + @($ExcludedPlugins | ForEach-Object { 'Data\$Templates$\' + $_ })
        foreach ($path in $paths) {
            $full = Join-Path $GameDir $path
            $archive = if ($path -like 'Data\*') { $archives[[IO.Path]::GetFileName($path)] }
            $state = if (-not (Test-Path -LiteralPath $full)) { if ($path -like 'Data\*') { 'not there yet' } else { 'missing' } }
            elseif ($path -in $steam.Changed) { 'changed' }
            elseif ($path -in $steam.Known) { 'original' }
            elseif ($archive) { try { Compare-ArchiveDll $full (Join-Path $GameDir "Data\$archive") } catch { 'not checked' } }
            else { 'not checked' }
            [PSCustomObject]@{ Path = $path; State = $state }
        }
    }

    # Lets a PowerShell window with admin rights look for paths in the exclusions of Windows Defender, and
    # add the ones that are not there. It ends with 10 plus the number of added paths.
    # It loads only modules that come with Windows. By default, PowerShell looks in the user's Documents
    # first, where any program can put a module with these commands, which would then get admin rights.
    function Add-DefenderExclusion([string[]]$Paths) {
        $list = @($Paths | ForEach-Object { ConvertTo-Quoted $_ }) -join ', '
        $command = "`$ErrorActionPreference = 'Stop'; `$env:PSModulePath = `$PSHOME + '\Modules'; " +
            "`$files = $list; `$old = (Get-MpPreference).ExclusionPath; " +
            "`$new = @(`$files | Where-Object { `$_ -notin `$old }); if (`$new) { Add-MpPreference -ExclusionPath `$new; " +
            "`$now = (Get-MpPreference).ExclusionPath; if (`$files | Where-Object { `$_ -notin `$now }) { exit 3 } }; exit (10 + `$new.Count)"
        Add-LogLine "   Command with admin rights: $command"
        $code = Start-Program "$PSHOME\powershell.exe" "-NoProfile -Command `"$command`"" -Admin
        if ($code -lt 10) { throw (T 'Windows Defender did not accept it (code {0}). It may be turned off, or managed by another program.' $code) }
        foreach ($path in $Paths) { Add-LogLine "   $ExcludedText$path" }    # for Get-SeenExclusion
        $what = if ($Paths.Count -eq 1) { $Paths[0] } else { T 'all {0} files' $Paths.Count }
        Write-Log (T '   OK: Windows Defender excludes {0}. Added now: {1}' $what ($code - 10)) -ForegroundColor Green
    }

    # Says whether Windows Defender is on. This can be read without admin rights.
    function Show-DefenderStatus {
        try {
            $status = Get-MpComputerStatus -ErrorAction Stop
            if ($status.AMRunningMode -eq 'Normal' -and $status.RealTimeProtectionEnabled) { Write-Log (T '   Windows Defender: on') }
            else { Write-Log (T '   Windows Defender: its real-time protection is off now (mode: {0}). If you use another antivirus, add the exclusions there.' $status.AMRunningMode) }
        }
        catch { Write-Log (T '   Windows Defender: could not be read. It may be turned off. If you use another antivirus, add the exclusions there.') }
    }

    # Returns the folder that Steam will install the game to, or nothing. With several libraries, asks.
    function Get-FutureGameDir {
        $libraries = @(try { Get-SteamLibrary } catch { })
        $libraries = @($libraries | Where-Object { Test-Path -LiteralPath "$_\steamapps" })
        if (-not $libraries) { return }
        $number = 1
        if ($libraries.Count -gt 1) {
            Write-Log (T '   The game folder was not found. These are your Steam libraries:')
            for ($i = 0; $i -lt $libraries.Count; $i++) { Write-Log "   $($i + 1). $($libraries[$i])" }
            $number = Read-Choice (T '   Number of the one you will install the game to. Enter = skip this step') $libraries.Count
            if (-not $number) { return }
        }
        return "$($libraries[$number - 1])\steamapps\common\$InstallDirName"
    }

    # Step 3. The user picks what to exclude: the folder, only the program files, or nothing.
    function Show-DefenderStep {
        $byHand = T 'Windows Security > Virus & threat protection > Manage settings > Add or remove exclusions'
        Write-Log ''
        Write-Log (T '3. Add the game to the exclusions of Windows Defender, so that it is not blocked or scanned.')
        Write-Log (T '   The authors ask for KmLib.dll, Gothic2.exe and the whole game folder.')
        Show-DefenderStatus
        # From here on, this function and the ones it calls use the future folder
        if (-not $GameDir) { $GameDir = Get-FutureGameDir }
        if (-not $GameDir) {
            Write-Log (T '   Skipped, because the game folder is not known. To add it yourself: {0}' $byHand)
            return
        }

        $files = @(Get-ExclusionFile)
        foreach ($file in $files) { Add-LogLine ('   {0,-51}{1}' -f $file.Path, $file.State) }
        $seen = Get-SeenExclusion
        $seenFiles = @($files | Where-Object { $seen[(Join-Path $GameDir $_.Path)] })
        $last = if ($seen[$GameDir]) { T 'the game folder ({0})' $seen[$GameDir] }
        elseif ($seenFiles.Count -gt 2) { T '{0} program files of the game' $seenFiles.Count }
        elseif ($seenFiles) { ($seenFiles | ForEach-Object { "$([IO.Path]::GetFileName($_.Path)) ($($seen[(Join-Path $GameDir $_.Path)]))" }) -join ', ' }
        else { T 'not known, because Windows shows the list only with admin rights' }
        Write-Log (T '   Excluded when this script last looked: {0}' $last)

        if (Test-Path -LiteralPath $GameDir) {
            $gone = @($files | Where-Object { $_.State -eq 'missing' } | ForEach-Object { $_.Path })
            if ($gone) {
                Write-Bad (T 'Missing: {0}. Windows Defender may have removed it. Add the exclusion first, then get the original back.' ($gone -join ', '))
                Write-Log "   $VerifyText"
            }
            $changed = @($files | Where-Object { $_.State -eq 'changed' } | ForEach-Object { $_.Path })
            if ($changed) {
                Write-Bad (T 'Not the original: {0}. Get the original back before you exclude it. Choice 2 leaves it out.' ($changed -join ', '))
                if ($seen[$GameDir] -or ($seenFiles.Path | Where-Object { $_ -in $changed })) { Write-Log (T '   It was excluded before. Remove that exclusion until you have the original, so that Windows Defender can check the file.') }
            }
            if ($changed -like 'System\*') { Write-Log "   $VerifyText" }
            if ($changed -like 'Data\*') { Write-Log (T '   Delete the file in Data\$Templates$. The game unpacks it again when it starts.') }
        }

        Write-Log ''
        Write-Log (T '   1. The whole game folder, as the authors ask: {0}' $GameDir)
        Write-Log (T '      Windows Defender then checks nothing in it, also not the plugins you download.')
        Write-Log (T '   2. Only the program files of the game: Gothic2.exe, KmLib.dll and the plugins that come with it.')
        Write-Log (T '      Windows Defender still checks everything else.')
        Write-Log (T '   To undo this, or to do it yourself: {0}' $byHand)
        if (-not (Get-Command Add-MpPreference -ErrorAction SilentlyContinue)) { return }
        $number = Read-Choice (T '   What do you want to exclude, 1 or 2? Windows will ask for permission. Enter = nothing') 2
        Add-LogLine "   What do you want to exclude, 1 or 2? $(if ($number) { $number } else { 'nothing' })"
        if (-not $number) { return }
        $paths = @(if ($number -eq 1) { $GameDir } else { $files | Where-Object { $_.State -ne 'changed' } | ForEach-Object { Join-Path $GameDir $_.Path } })
        try { Add-DefenderExclusion $paths } catch { Write-Bad $_.Exception.Message }
    }

    # Returns On, Evaluation or Off, or nothing if this Windows does not have it. Microsoft documents these
    # values for testing. This script never changes them.
    function Get-SmartAppControl {
        $state = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue).VerifiedAndReputablePolicyState
        if ($null -ne $state) { return @{ 0 = 'Off'; 1 = 'On'; 2 = 'Evaluation' }[[int]$state] }
    }

    function Show-Step {
        function Write-Good([string]$Text) { Write-Log (T '   OK: {0}' $Text) -ForegroundColor Green }
        function Write-Bad([string]$Text) { Write-Log (T '   PROBLEM: {0}' $Text) -ForegroundColor Yellow }
        # Asks, then does it. Returns whether it was done. A failure does not stop the other steps.
        function Invoke-Offer([string]$Question, [scriptblock]$Action) {
            if (-not (Read-YesNo "   $Question")) { return $false }
            try { & $Action | Out-Null; return $true }
            catch { Write-Bad $_.Exception.Message; return $false }
        }
        $VerifyText = T 'In Steam, right-click the game > Properties > Installed Files > Verify integrity of game files.'
        # Another game in the same Steam library must not be taken for Archolos here
        $installed = [bool](Read-SteamAppFile $GameDir) -and (Split-Path $GameDir -Leaf) -eq $InstallDirName

        Write-Log (T 'Recommended setup from the game''s authors, step by step. They ask you to do all of it.')
        Write-Log (T 'You decide about each step. Nothing changes without your yes, and Enter skips a step.')

        Write-Log ''
        Write-Log (T '1. Reinstall the game completely, so that no old files are left.')
        Write-Log ''
        Write-Log (T '   RECOMMENDED by the authors: a full reinstall. You do this yourself in Steam:') -ForegroundColor Cyan
        if ($GameDir) {
            $saves = @(Get-ChildItem -LiteralPath $GameDir -Directory -Filter 'saves*')
            foreach ($folder in $saves) { Write-Log (T '   - Copy your saves to another place: {0}' $folder.FullName) }
            if (-not $saves) { Write-Log (T '   - There are no saves in the game folder that you need to copy.') }
        }
        else { Write-Log (T '   - Copy your saves to another place. They are in the game folder, in a folder that starts with "saves".') }
        Write-Log (T '   - In Steam, right-click the game > Manage > Uninstall.')
        if ($GameDir) { Write-Log (T '   - Delete the game folder if it is still there: {0}' $GameDir) }
        else { Write-Log (T '   - Delete the game folder if it is still there.') }
        Write-Log (T '   - Do steps 3 and 4 below before you install the game again, so that Windows leaves the new files alone.')
        Write-Log (T '   - Install the game again in Steam, and copy your saves back.')

        Write-Log ''
        Write-Log (T '   ALTERNATIVE without downloading the whole game again:') -ForegroundColor Cyan
        $asked = $false
        if ($installed) {
            Write-Log (T '   This script moves files that are not from Steam to a backup folder, and Steam verifies the rest after step 6. Your saves stay where they are.')
            Write-Log ''
            try {
                Confirm-FileList
                [void](Test-GameFile)
                if ($FileCount.Unexpected -gt 0) {
                    $asked = $true
                    [void](Invoke-Offer (T 'Use the alternative and move the unexpected files ({0}) to a backup folder now? This includes mods you added yourself.' $FileCount.Unexpected) { Invoke-StepCleanup })
                }
                else { Write-Log (T '   There is nothing to move now.') }
                if (Get-Extra) { Write-Hint (T '   What this script installed stays. To remove it too,') 'Uninstall all' }
            }
            catch { Write-Bad $_.Exception.Message }
        }
        else { Write-Log (T '   Not possible here, because this is not a game folder that Steam has installed.') }
        # Without a stop, this step would scroll away before the first question
        if (-not $asked) { [void](Read-Answer (T '   Press Enter to go on with step 2')) }

        Write-Log ''
        Write-Log (T '2. Do not add Union yourself. Version 2.0 of the game already includes it.')
        if ($GameDir) {
            $union = Compare-SteamFile $UnionFiles
            if (-not $union.Known) { Write-Log (T '   Could not check this, because Steam has no data about these files on this PC.') }
            elseif ($union.Changed) {
                Write-Bad (T 'These files are missing or not the ones from Steam: {0}' ($union.Changed -join ', '))
                Write-Log "   $VerifyText"
            }
            else { Write-Good (T 'The game''s own Union is in place.') }
        }

        Show-DefenderStep

        Write-Log ''
        Write-Log (T '4. Turn off Smart App Control in Windows Security, so that it does not block the game.')
        $control = Get-SmartAppControl
        if (-not $control) { Write-Good (T 'Smart App Control was not found on this PC.') }
        elseif ($control -eq 'Off') { Write-Good (T 'Smart App Control is off.') }
        else {
            if ($control -eq 'On') { Write-Bad (T 'Smart App Control is on.') }
            else { Write-Bad (T 'Smart App Control is in evaluation mode. It does not block anything yet, but Windows may turn it on by itself.') }
            Write-Log (T '   This script does not change it, because it protects the whole PC and has no exceptions for single programs. On some versions of Windows, you can only turn it on again by resetting Windows.') -ForegroundColor Yellow
            Write-Log (T '   To turn it off: Windows Security > App & browser control > Smart App Control settings > Off')
            [void](Invoke-Offer (T 'Open this page in Windows Security now?') { Start-Program 'windowsdefender://smartapp/' })
        }

        Write-Log ''
        Write-Log (T '5. Reinstall the Microsoft Visual C++ Redistributable All-in-One, so that all libraries are up to date.')
        $runtime = Get-VcRuntime
        if ($runtime) { Write-Log (T '   Installed now: version {0} (x86)' $runtime) } else { Write-Bad (T 'The current runtime (x86) is not installed.') }
        Write-Log (T '   To do it yourself: {0} from {1}' $RuntimeFile $RuntimeUrl)
        if ('AMD64' -in $env:PROCESSOR_ARCHITECTURE, $env:PROCESSOR_ARCHITEW6432) {
            Write-Log (T '   The package (33 MB) is made by abbodi1406, not by Microsoft. It replaces the installed versions with the current ones, for all programs on this PC.')
            if (Invoke-Offer (T 'Download and install it now? Windows will ask for permission.') { Install-VcRuntime }) { Write-Good (T 'The installer has finished. Installed now: version {0} (x86)' (Get-VcRuntime)) }
        }

        Write-Log ''
        Write-Log (T '6. Make sure that the game supports your language.')
        $state = Get-LanguageState
        if ($state.HasFiles) { Write-Good (T 'Steam is set to {0}, and the game has files for it.' $state.Name) }
        elseif ($state) { Write-Bad (T 'Steam is set to {0}, but the {1} has no files for it.' $state.Name $state.Branch) }
        Write-Hint (T '   For the languages on each Steam branch, and how to switch,') 'Language'
        Write-Log (T '   For the GOG version, see the news channel on the authors'' server.')

        # Last, so that the exclusions are there before Steam brings files back
        if ($installed) {
            Write-Log ''
            Write-Log (T 'Last part of the alternative in step 1: Steam can compare all game files now and download only the ones that are missing or changed. You do not need this after a full reinstall.')
            if (Invoke-Offer (T 'Let Steam verify the game files now?') { Start-Program "steam://validate/$AppId" }) {
                Write-Log (T '   Steam is checking the files. When it is done, check the game files again.')
                if (-not (Test-SystemZip $GameDir)) { Write-Log (T '   The script then offers to save the System folder, so that you can restore it later.') }
            }
        }
    }

    # Unpacks the renderer without touching the game.
    function Expand-Renderer {
        $release = Save-Renderer
        $target = Join-Path $UnpackTo "$RendererName-$($release.Tag)"
        if (Test-Path -LiteralPath $target) { throw "$target already exists." }
        if (-not $PSCmdlet.ShouldProcess($target, "Unpack $RendererName $($release.Tag)")) { return }
        [void][IO.Directory]::CreateDirectory($UnpackTo)
        Copy-Item -LiteralPath $release.Folder -Destination $target -Recurse
        Write-Log "Unpacked $RendererName $($release.Tag) to $target" -ForegroundColor Green
    }

    # Installs the renderer and the optional plugins with the given names. Without names, asks whether to
    # install it, and shows the optional plugins only with -RendererPlugins.
    function Install-Renderer([string]$Names) {
        $release = Save-Renderer
        $content = Get-RendererContent $release.Folder
        $optional = @($content.Optional.Keys | Sort-Object)
        $recorded = @(Get-Extra | ForEach-Object { $_.Name })
        Write-Log (T '{0} {1}, released {2}: DirectX 11 renderer by Rebrond, based on GD3D11 by SaiyansKing' $RendererName $release.Tag $release.Date)
        Write-Log (T 'The author says that AI tools helped to make the changes. Details: {0}' $release.Page)
        Show-RuntimeWarning 'renderer' $content.System.Source

        $hint = -not $Names -and -not $RendererPlugins
        if (-not $Names) {
            if (-not (Read-YesNo (T 'Install {0} {1}?' $RendererName $release.Tag) -DefaultYes)) { Write-Log (T 'Nothing was installed.'); return }
            if ($RendererPlugins -and -not $optional) { Write-Log (T 'This release has no optional plugins.') }
            if ($RendererPlugins -and $optional) {
                if ($content.About) { Write-Host ''; Write-Host ([IO.File]::ReadAllText($content.About) -replace '[^\x20-\x7e\r\n\t]') }
                Write-Host (T 'Optional plugins:')
                for ($i = 0; $i -lt $optional.Count; $i++) {
                    Write-Host ('{0,3}. {1}{2}' -f ($i + 1), $optional[$i], $(if ($optional[$i] -in $recorded) { " $(T '[installed]')" }))
                }
                $Names = Read-Answer (T 'Numbers or names to add, separated by commas. Enter = none')
            }
        }
        $picked = @(switch ("$Names".Trim()) {
                'all' { $optional }
                'none' { }
                default { Resolve-Name $Names $optional }
            })
        # Plugins that are already installed are updated with the renderer
        $picked += @($optional | Where-Object { $_ -in $recorded -and $_ -notin $picked })

        # Files that another renderer or a texture pack left in the renderer's folder
        $expected = @(Read-ListFile $ListFile)
        $folder = Join-Path $GameDir 'System\GD3D11'
        $others = @(if ($RendererName -notin $recorded -and (Test-Path -LiteralPath $folder)) {
                $keep = $expected + $content.System.Path + 'System\GD3D11\UserSettings.ini'
                Get-ChildItem -LiteralPath $folder -Recurse -File -Force |
                    ForEach-Object { $_.FullName.Substring($GameDir.Length + 1) } | Where-Object { $_ -notin $keep }
            })
        $move = $others -and -not $WhatIfPreference -and
            ($Cleanup -or (Read-YesNo (T 'System\GD3D11 has {0} other files, from another renderer or a texture pack. Move them to the backup folder?' $others.Count) -DefaultYes))

        foreach ($name in @($RendererName) + $picked) {
            $items = if ($name -eq $RendererName) { $content.System } else { $content.Optional[$name] }
            if (Test-ExtraCurrent $name $items) { Write-Log (T '{0} is already installed and up to date' $name) }
            else { Install-Extra $name $release.Page $release.Tag $items }
        }

        if ($move) {
            foreach ($path in $others) {
                Backup-GameFile $path 'replaced' -Move
                Add-LogLine "MOVED      $path"
                Remove-EmptyDir ([IO.Path]::GetDirectoryName((Join-Path $GameDir $path)))
            }
            # Uninstalling must not bring back only a part of the old renderer
            $extras = @(Get-Extra)
            foreach ($file in ($extras | Where-Object { $_.Name -eq $RendererName }).Files) {
                if ($file.Path -notin $expected) { $file.Original = '' }
            }
            Save-Extra $extras
            Write-Log (T 'Moved {0} files of the old renderer to the backup folder' $others.Count)
        }
        elseif ($others) { Write-LogWarning (T 'System\GD3D11 still has {0} other files. If the graphics have problems, these may be the reason.' $others.Count) }

        $rest = @($optional | Where-Object { $_ -notin $picked })
        if ($hint -and $rest) { Write-Hint (T 'Optional plugins were left out: {0}. To choose from them,' ($rest -join ', ')) 'RendererPlugins' }
    }

    # Returns $Languages with the branches that have files right now.
    function Get-CurrentLanguage {
        $depots = (Get-WebJson $SteamInfoUrl).data.$AppId.depots
        $current = @(foreach ($depot in $depots.PSObject.Properties) {
                $id = [string]$depot.Value.config.language
                # Not from Valve, and shown on screen, so nothing but plain names
                if ($id -notmatch '^[a-z_]{1,30}\z') { continue }
                $branches = @(foreach ($m in $depot.Value.manifests.PSObject.Properties) {
                        if ([int64]$m.Value.size -gt 0) { $m.Name }
                    })
                $name = ($Languages | Where-Object { $_.Id -eq $id }).Name
                if (-not $name) { $name = $id.Substring(0, 1).ToUpper() + $id.Substring(1) }
                [PSCustomObject]@{ Id = $id; Name = $name; Depot = $depot.Name; Branches = $branches }
            })
        if (-not ($current | Where-Object { $_.Branches -contains 'public' })) { throw 'The answer has no languages in it.' }
        # Best supported first
        return $current | Sort-Object @{ Expression = { $_.Branches -contains 'public' }; Descending = $true }, @{ Expression = { $_.Branches.Count }; Descending = $true }, Name
    }

    # Returns the language with the given name or number in the list.
    function Resolve-Language([string]$Text, $List) {
        $Text = $Text.Trim()
        $lang = $List | Where-Object { $_.Id -eq $Text -or $_.Name -eq $Text -or (T $_.Name) -eq $Text }
        if (-not $lang -and $Text -match '^\d{1,2}$' -and [int]$Text -ge 1 -and [int]$Text -le $List.Count) { $lang = $List[[int]$Text - 1] }
        if (-not $lang) { throw (T 'Unknown language: {0}. Known: {1}' $Text (($List | ForEach-Object { T $_.Name }) -join ', ')) }
        return $lang
    }

    # Shows the languages on each branch, then the steps for the wanted one. Without a name, asks for it.
    function Show-LanguageAdvice([string]$Wanted) {
        $choice = Get-SteamChoice $GameDir
        Write-Log (T 'Looking up the current languages on Steam...')
        try { $list = @(Get-CurrentLanguage); $source = T 'Steam data from just now' }
        catch {
            $list = $Languages
            $source = T 'as of {0}' $LanguagesDate
            Write-LogWarning (T 'Could not get current data: {0} Showing what Steam had on {1}.' $_.Exception.Message $LanguagesDate)
        }
        $list = @($list)
        $lang = if ($Wanted) { Resolve-Language $Wanted $list }

        Write-Log ''
        Write-Log (T 'Languages on Steam, {0}' $source)
        $shown = @('public', 'crowdin', 'v1.2.11') + $choice.Branch | Select-Object -Unique
        $names = @($list | ForEach-Object { T $_.Name })
        $base = T 'base branch'
        $first = ($names | Measure-Object Length -Maximum).Maximum + 2
        $first = [Math]::Max(24, $first)
        $width = [Math]::Max(14, $base.Length + 2)
        $rows = @(, (@('', (T 'Language')) + ($shown -replace '^public$', $base)))
        for ($i = 0; $i -lt $list.Count; $i++) {
            $rows += , (@(('{0,3}.' -f ($i + 1)), $names[$i]) + @($shown | ForEach-Object { if ($list[$i].Branches -contains $_) { T 'yes' } else { '-' } }))
        }
        function Format-Row([string[]]$Cells) { $Cells[0].PadRight(5) + $Cells[1].PadRight($first) + -join ($Cells | Select-Object -Skip 2 | ForEach-Object { $_.PadRight($width) }) }
        foreach ($row in $rows) {
            Write-Host (Format-Row $row)
            Add-LogLine (Format-Row @($row | ForEach-Object { Get-English $_ }))
        }
        Write-Log ''
        $now = $list | Where-Object { $_.Id -eq $choice.Language } | ForEach-Object { T $_.Name }
        if ($now) { Write-Log (T 'Steam is set to: {0}, {1}' $now (Get-BranchName $choice.Branch)) }
        if (-not $lang) {
            $default = if ($now) { $now } else { T 'none' }
            $answer = "$(Read-Answer (T 'Number or name of the language you want to play in. Enter = {0}' $default))".Trim()
            if ($answer) { Add-LogLine "Language picked: $answer" }
            $lang = if ($answer) { Resolve-Language $answer $list } else { $list | Where-Object { $_.Id -eq $choice.Language } }
            Write-Log ''
        }
        if (-not $lang) {
            if ($Menu) { Write-Log (T 'For exact steps, choose this again and type a language.') }
            else { Write-Log (T 'For exact steps, add a language, such as -Language Spanish.') }
            return
        }

        $name = T $lang.Name
        $setLanguage = T 'Properties > General > Language: {0}' $name
        if ($lang.Branches -contains $choice.Branch) {
            if ($lang.Id -eq $choice.Language) {
                Write-Log (T '{0} is available on this branch. There is nothing to change.' $name) -ForegroundColor Green
                return
            }
            Write-Log (T '{0} is available on this branch. To switch, right-click the game in Steam:' $name)
            Write-Log "    $setLanguage"
        }
        else {
            $setBase = T 'Properties > Game Versions & Betas: {0}' 'Default Public Version'
            $options = @()
            if ($lang.Branches -contains 'public') { $options += , @((T 'Play in {0} on the base branch.' $name), $setBase, $setLanguage) }
            if ($lang.Branches -contains 'crowdin') {
                $options += , @((T 'Play in {0} on the "crowdin" branch. It has the latest translations. Text that is not translated yet is in English.' $name), (T 'Properties > Game Versions & Betas: {0}' 'crowdin'), $setLanguage)
            }
            if ($lang.Branches -notcontains 'public') {
                $options += , @((T 'Play in {0} on the base branch.' (T 'English')), $setBase, (T 'Properties > General > Language: {0}' (T 'English')))
            }
            if ($lang.Branches -contains 'v1.2.11') {
                $options += , @((T 'Play the old version in {0}, without the 2.0 update.' $name), (T 'Properties > Game Versions & Betas: {0}' 'v1.2.11'), $setLanguage)
            }
            Write-Log (T '{0} is not available on the {1}. Right-click the game in Steam and do one of these:' $name (Get-BranchName $choice.Branch)) -ForegroundColor Yellow
            for ($i = 0; $i -lt $options.Count; $i++) {
                Write-Log "  $($i + 1). $($options[$i][0])"
                foreach ($step in $options[$i][1..2]) { Write-Log "       $step" }
            }
            Write-Log (T 'Back up your saves before you change the branch. A save may not work in another version.')
        }
        Write-Log (T 'When Steam has finished downloading, run the check again. It will offer to update its file list.')
        if ((Read-SteamAppFile $GameDir) -and (Read-YesNo (T 'Open the game''s properties in Steam now?'))) { Start-Program "steam://gameproperties/$AppId" }
    }

    function Read-Varint([byte[]]$Bytes, [ref]$Pos) {
        [uint64]$value = 0
        $shift = 0
        do {
            $b = $Bytes[$Pos.Value]
            $Pos.Value++
            $value = $value -bor ([uint64]($b -band 0x7F) -shl $shift)
            $shift += 7
        } while ($b -band 0x80)
        return $value
    }

    # Minimal protobuf reader: emits the fields found between Start and End.
    function Read-ProtoField([byte[]]$Bytes, [int]$Start, [int]$End) {
        $p = $Start
        while ($p -lt $End) {
            $tag = Read-Varint $Bytes ([ref]$p)
            $field = [PSCustomObject]@{ Id = [int]($tag -shr 3); Value = [uint64]0; Start = 0; Length = 0 }
            switch ([int]($tag -band 7)) {
                0 { $field.Value = Read-Varint $Bytes ([ref]$p) }
                1 { $p += 8 }
                2 {
                    $field.Length = [int](Read-Varint $Bytes ([ref]$p))
                    $field.Start = $p
                    $p += $field.Length
                }
                5 { $p += 4 }
                default { throw "Unsupported protobuf wire type at byte $p." }
            }
            if ($p -gt $End) { throw 'The manifest is truncated.' }
            $field
        }
    }

    # Emits the Path and Sha1 of the files in a Steam depot manifest, without directory entries.
    function Read-DepotManifest([string]$Path) {
        $bytes = [IO.File]::ReadAllBytes($Path)
        $files = New-Object System.Collections.Generic.List[object]
        $sawPayload = $false
        $pos = 0
        while ($pos + 8 -le $bytes.Length) {
            $magic = '{0:X8}' -f [BitConverter]::ToUInt32($bytes, $pos)
            if ($magic -eq '32C415AB') { break }    # end of manifest
            $start = $pos + 8
            $end = $start + [BitConverter]::ToInt32($bytes, $pos + 4)
            # A negative length would go back and never end
            if ($end -lt $start -or $end -gt $bytes.Length) { throw "Truncated manifest: $Path" }
            if ($magic -eq '71F617D0') {            # payload: one entry per file
                $sawPayload = $true
                foreach ($entry in (Read-ProtoField $bytes $start $end)) {
                    if ($entry.Id -ne 1) { continue }
                    $name = $null
                    $flags = [uint64]0
                    $sha1 = ''
                    foreach ($f in (Read-ProtoField $bytes $entry.Start ($entry.Start + $entry.Length))) {
                        if ($f.Id -eq 1) { $name = [Text.Encoding]::UTF8.GetString($bytes, $f.Start, $f.Length) }
                        elseif ($f.Id -eq 3) { $flags = $f.Value }
                        elseif ($f.Id -eq 5 -and $f.Length -eq 20) { $sha1 = [BitConverter]::ToString($bytes, $f.Start, 20).Replace('-', '') }
                    }
                    if (-not ($flags -band 64)) { $files.Add([PSCustomObject]@{ Path = $name.TrimEnd([char]0).Replace('/', '\'); Sha1 = $sha1 }) }
                }
            }
            elseif ($magic -eq '1F4812BE') {        # metadata
                foreach ($f in (Read-ProtoField $bytes $start $end)) {
                    if ($f.Id -eq 4 -and $f.Value -ne 0) { throw "File names are encrypted in $Path" }
                }
            }
            elseif ($magic -ne '1B81B817') {        # anything but the signature
                throw "Not a supported Steam manifest: $Path"
            }
            $pos = $end
        }
        if (-not $sawPayload) { throw "No file entries section in $Path" }
        return $files
    }

    function Update-FileList {
        $manifests = @(Get-InstalledManifest $GameDir)
        if ($manifests.Count -eq 0) { throw "No installed depots found in appmanifest_$AppId.acf for $GameDir" }
        $cache = Join-Path (Get-SteamDir) 'depotcache'
        $all = New-Object 'System.Collections.Generic.SortedSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($manifest in $manifests) {
            $path = Join-Path $cache "$manifest.manifest"
            if (-not (Test-Path -LiteralPath $path)) {
                throw (T 'Steam has no cached manifest {0}. Run ''Verify integrity of game files'' in Steam, then try again.' $path)
            }
            $files = @(Read-DepotManifest $path)
            Write-Log (T 'Depot {0}: {1} files' $manifest $files.Count)
            foreach ($file in $files) { [void]$all.Add($file.Path) }
        }
        if ($all.Count -eq 0) { throw 'The manifests contain no files; the list was not written.' }
        $lines = @('# Expected files, relative to the game directory. Generated by ArcholosTroubleshooting.ps1.',
            "# Manifests: $($manifests -join ', ')") + @($all)
        [IO.File]::WriteAllLines($ListFile, [string[]]$lines)
        Write-Log (T 'Wrote {0} paths to {1}' $all.Count $ListFile) -ForegroundColor Green
    }

    function Read-ListFile([string]$Path) {
        Get-Content -LiteralPath $Path -Encoding UTF8 |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -and -not $_.StartsWith('#') } |
            ForEach-Object { $_.Replace('/', '\') }
    }

    # Returns what the user types, or nothing with powershell -NonInteractive.
    function Read-Answer([string]$Question) {
        try { return [string](Read-Host $Question) } catch { return }
    }

    # Asks until the answer is a number from the list. Returns 0 for Enter or no.
    function Read-Choice([string]$Question, [int]$Count) {
        while ($true) {
            $answer = "$(Read-Answer $Question)".Trim()
            if (-not $answer -or $answer -match '^n\p{L}*$') { return 0 }
            if ($answer -match '^[1-9]\d?$' -and [int]$answer -le $Count) { return [int]$answer }
            Write-Host (T 'Not in the list: {0}' $answer) -ForegroundColor Yellow
        }
    }

    # Enter means the default. Yes needs someone at the keyboard, not just the end of piped input.
    # The first letter of "yes" in the player's language counts, and y always does.
    function Read-YesNo([string]$Question, [switch]$DefaultYes) {
        $y = (T 'y/n').Split('/')[0]
        $choices = if ($DefaultYes) { "[$($y.ToUpper())/n]" } else { "[$y/N]" }
        $answer = Read-Answer "$Question $choices"
        $yes = ($answer -match '^\s*(\p{L})' -and $Matches[1] -in 'y', $y) -or ($DefaultYes -and $null -ne $answer -and -not $answer.Trim() -and -not [Console]::IsInputRedirected)
        Add-LogLine "$(Get-English $Question) $(if ($yes) { 'yes' } else { 'no' })"
        return $yes
    }

    # Makes sure there is a list for the installed game, and offers to build it if not.
    function Confirm-FileList {
        $exists = Test-Path -LiteralPath $ListFile
        $header = if ($exists) {
            Get-Content -LiteralPath $ListFile -Encoding UTF8 | Where-Object { $_ -like '# Manifests: *' } | Select-Object -First 1
        }
        $installed = @(Get-InstalledManifest $GameDir) -join ', '

        if ($exists -and (-not $header -or -not $installed)) {
            Write-LogWarning (T 'Could not confirm that the list matches this game version and language.')
            return
        }
        if (-not $exists -and -not $installed) {
            throw (T '{0} does not exist, and it can''t be built because Steam has no data for {1}' $ListFile $GameDir)
        }
        if ($header -eq "# Manifests: $installed") { return }

        if ($exists) { Write-LogWarning (T 'The file list was made for a different game version, language or DLC set.') }
        else { Write-LogWarning (T 'There is no file list yet.') }
        if (Read-YesNo (T 'Build a matching list from Steam''s data on this PC? Nothing is downloaded.') -DefaultYes) { Update-FileList; return }

        if (-not $exists) { throw (T 'The check needs a file list. Run again and answer Y, or run with -UpdateList.') }
        # With the wrong list, valid game files could look unexpected
        if ($Cleanup -or $Renderer) { throw (T 'This needs a matching file list. Run again and answer Y, or run with -UpdateList. Nothing was changed.') }
    }

    # A new folder for every run. It is only created when a file goes into it.
    function Get-BackupDir { "${GameDir}_removed\" + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') }

    # Moves or copies a game file to the backup folder, keeping its relative path.
    function Backup-GameFile([string]$RelativePath, [string]$Group, [switch]$Move) {
        $source = Join-Path $GameDir $RelativePath
        $target = Join-Path (Join-Path $BackupDir $Group) $RelativePath
        [void][IO.Directory]::CreateDirectory((Split-Path $target -Parent))
        if ($Move) { Move-Item -LiteralPath $source -Destination $target -Force }
        else { Copy-Item -LiteralPath $source -Destination $target -Force }
    }

    # Removes the folder and its parents, up to the game directory, for as long as they are empty.
    function Remove-EmptyDir([string]$Dir) {
        while ($Dir.Length -gt $GameDir.Length -and -not (Get-ChildItem -LiteralPath $Dir -Force | Select-Object -First 1)) {
            try { [IO.Directory]::Delete($Dir) } catch { return }    # a leftover empty folder is harmless
            $Dir = [IO.Path]::GetDirectoryName($Dir)
        }
    }

    function Test-SystemZip([string]$Dir) { return $Dir -and (Test-Path -LiteralPath (Join-Path $Dir 'system.zip') -PathType Leaf) }

    # Returns the files from System that are not the ones from Steam. Text files are left out, because the
    # game and the player change their settings in them.
    function Get-ReplacedSystemFile([string[]]$Paths) {
        return (Compare-SteamFile $Paths).Changed | Where-Object { $_ -notmatch '\.(ini|d|txt)$' }
    }

    # If there is no system.zip, offers to make one. Only the game's own files go in, and only if they are
    # the originals, so that a restore never brings a replaced file back.
    function Save-SystemDir {
        if ((Test-SystemZip $GameDir) -or $Asked[$GameDir]) { return }
        $files = @(Read-ListFile $ListFile | Where-Object { $_ -like 'System\*' })
        $known = (Compare-SteamFile $files).Known
        # Without Steam's data nothing can be compared, and missing files have been reported already
        if (-not $files -or ($files | Where-Object { $_ -notin $known -or -not (Test-Path -LiteralPath (Join-Path $GameDir $_)) })) { return }
        $replaced = @(Get-ReplacedSystemFile $files)
        if ($replaced) {
            Write-LogWarning (T 'These files are not the ones from Steam: {0}. To get the originals, run ''Verify integrity of game files'' in Steam. After that, the check offers to save the System folder.' ($replaced -join ', '))
            return
        }

        $Asked[$GameDir] = $true
        Write-Log ''
        $extras = @(Get-Extra | Where-Object { $_.Files.Path -like 'System\*' } | ForEach-Object { $_.Name })
        Write-Log (T 'There is no system.zip in the game folder. With one, this script can put the game''s own files in System back if a mod replaces them.')
        Write-Log (T '  Goes into the zip: the {0} files that belong to the game. The programs are the originals from Steam. Text files such as Gothic.ini are saved with your current settings.' $files.Count)
        if ($extras) { Write-Log (T '  Stays out: everything else in System, such as mods and what this script installed there ({0}). A restore does not change or remove it.' ($extras -join ', ')) }
        else { Write-Log (T '  Stays out: everything else in System, such as mods. A restore does not change or remove it.') }
        Write-Log (T 'The script can''t tell whether the game works. Say yes only if you have played with these settings and they are worth keeping.')
        # No is the default, because only the player knows the answer
        if (-not (Read-YesNo (T 'Does the game work, and do you want to save these files to system.zip?'))) {
            Write-Log (T 'Nothing was saved. The check offers it again the next time you start the script.')
            return
        }
        $path = Join-Path $GameDir 'system.zip'
        try {
            Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
            $zip = [IO.Compression.ZipFile]::Open("$path.new", 'Create')
            try { foreach ($file in $files) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $GameDir $file), $file.Replace('\', '/')) } }
            finally { $zip.Dispose() }
            Move-Item -LiteralPath "$path.new" -Destination $path
            Write-Log (T 'Saved {0} files to {1}' $files.Count $path) -ForegroundColor Green
        }
        catch { Write-LogWarning (T 'system.zip was not made: {0}' $_.Exception.Message) }
        finally { if (Test-Path -LiteralPath "$path.new") { Remove-Item -LiteralPath "$path.new" -Force } }
    }

    function Restore-SystemDir {
        $zipPath = Join-Path $GameDir 'system.zip'
        if (-not (Test-Path -LiteralPath $zipPath -PathType Leaf)) { throw (T '{0} does not exist.' $zipPath) }
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

        $staging = Join-Path ([IO.Path]::GetTempPath()) ('archolos-system-' + [guid]::NewGuid().ToString('N'))
        $zip = [IO.Compression.ZipFile]::OpenRead($zipPath)
        try {
            $files = @()
            $systemRoot = Join-Path $GameDir 'System\'
            foreach ($entry in $zip.Entries) {
                $name = $entry.FullName.Replace('/', '\')
                if ($name -notlike 'system\*' -or $name.EndsWith('\')) { continue }
                $full = [IO.Path]::GetFullPath((Join-Path $GameDir $name))
                if (-not $full.StartsWith($systemRoot, [StringComparison]::OrdinalIgnoreCase)) {
                    throw "system.zip has an entry that points outside the System folder: $name"
                }
                $files += [PSCustomObject]@{ Entry = $entry; Path = $full.Substring($GameDir.Length + 1) }
            }
            if ($files.Count -eq 0) { throw (T 'system.zip has no files in a top-level System folder.') }
            if (-not $PSCmdlet.ShouldProcess($systemRoot, "Unpack $($files.Count) files from system.zip")) { return }

            # Unpack everything first, so a damaged zip can't leave System half restored.
            foreach ($file in $files) {
                $staged = Join-Path $staging $file.Path
                [void][IO.Directory]::CreateDirectory((Split-Path $staged -Parent))
                [IO.Compression.ZipFileExtensions]::ExtractToFile($file.Entry, $staged, $true)
            }
            foreach ($file in $files) {
                $target = Join-Path $GameDir $file.Path
                if (Test-Path -LiteralPath $target) { Backup-GameFile $file.Path 'overwritten' }
                [void][IO.Directory]::CreateDirectory((Split-Path $target -Parent))
                Copy-Item -LiteralPath (Join-Path $staging $file.Path) -Destination $target -Force
                Add-LogLine "RESTORED   $($file.Path)"
            }
            Write-Log (T 'Restored {0} files from system.zip' $files.Count) -ForegroundColor Green
            $replaced = @(Get-ReplacedSystemFile $files.Path)
            if ($replaced) { Write-LogWarning (T 'These files from system.zip are not the ones from Steam: {0}. The zip may be from another version of the game. If so, delete it, run ''Verify integrity of game files'' in Steam and check again. The check then offers to make a new one.' ($replaced -join ', ')) }
        }
        finally {
            $zip.Dispose()
            if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
        }
    }

    function New-PatternList([string[]]$Patterns) {
        foreach ($p in $Patterns) { New-Object System.Management.Automation.WildcardPattern($p.Replace('/', '\'), 'IgnoreCase') }
    }

    function Test-Pattern([string]$Path, $Patterns) {
        foreach ($p in $Patterns) { if ($p.IsMatch($Path)) { return $true } }
        return $false
    }

    # Logs every path. On screen, a folder with many of them becomes one line.
    # Returns whether any lines were left out on screen.
    function Show-Finding([string]$Kind, [string[]]$Paths, [ConsoleColor]$Color) {
        foreach ($path in $Paths) { Add-LogLine ('{0,-11}{1}' -f $Kind, $path) }
        $label = if ($Kind -eq 'MISSING') { T 'MISSING' } else { T 'UNEXPECTED' }
        $label = $label.PadRight([Math]::Max(11, $label.Length + 1))
        $shortened = $false
        # Up to two folder levels: "System\GD3D11\", "System\" or "" for the game directory itself
        $groups = $Paths | Group-Object {
            $parts = $_.Split('\')
            -join ($parts | Select-Object -First ([Math]::Min(2, $parts.Count - 1)) | ForEach-Object { "$_\" })
        }
        foreach ($group in $groups) {
            $isSubfolder = $group.Name.Split('\').Count -gt 2
            $limit = if ($isSubfolder) { 10 } else { 25 }
            # Without a log, the screen is the only place that has the full list
            if ($group.Count -le $limit -or $LogState.Failed) {
                foreach ($path in $group.Group) { Write-Host "$label$path" -ForegroundColor $Color }
                continue
            }
            $shortened = $true
            $name = if ($group.Name) { $group.Name } else { T 'the game folder' }
            $text = if ($isSubfolder) { T '{0} ({1} files)' $name $group.Count } else { T '{0} ({1} files, not counting subfolders)' $name $group.Count }
            Write-Host "$label$text" -ForegroundColor $Color
        }
        return $shortened
    }

    function Test-GameFile {
        $expected = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($path in (Read-ListFile $ListFile)) { [void]$expected.Add($path) }
        if ($expected.Count -eq 0) { throw "$ListFile contains no paths." }

        $ignoredPatterns = @(New-PatternList ($IgnoredWarnings + $Ignore))
        $generatedPatterns = @(New-PatternList $GeneratedFiles)

        # An unreadable folder stops the check, so it can't be mistaken for a clean result.
        $actual = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($file in (Get-ChildItem -LiteralPath $GameDir -Recurse -File -Force)) {
            [void]$actual.Add($file.FullName.Substring($GameDir.Length + 1))
        }

        $extras = @(Get-Extra)
        $extraFiles = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($file in $extras.Files) { if ($file) { [void]$extraFiles.Add($file.Path) } }
        # The renderer keeps its settings here, and may add files while the game runs
        if ($RendererName -in $extras.Name) { $ignoredPatterns += New-PatternList 'System\GD3D11\*' }

        $ignored = 0
        $missing = @()
        $unexpected = @()
        $generated = @()
        foreach ($path in ($expected | Sort-Object)) {
            if ($actual.Contains($path)) { continue }
            if (Test-Pattern $path $ignoredPatterns) { $ignored++ } else { $missing += $path }
        }
        foreach ($path in ($actual | Sort-Object)) {
            if ($expected.Contains($path)) { continue }
            if ($extraFiles.Contains($path)) { continue }
            if (Test-Pattern $path $ignoredPatterns) { $ignored++ }
            elseif (Test-Pattern $path $generatedPatterns) { $generated += $path }
            else { $unexpected += $path }
        }

        # The steps have shown all of this just before their cleanup
        if (-not ($Steps -and $Cleanup)) {
            $shortened = $false
            if ($missing) { $shortened = Show-Finding 'MISSING' $missing Red }
            if ($unexpected) { $shortened = (Show-Finding 'UNEXPECTED' $unexpected Yellow) -or $shortened }
            if ($shortened) { Write-Host (T 'Full list: {0}' $LogFile) }

            Write-Log ''
            Write-Log (T 'Game directory: {0}' $GameDir)
            Write-Log (T 'Expected: {0}  Missing: {1}  Unexpected: {2}  Ignored: {3}  Created by the game: {4}' $expected.Count $missing.Count $unexpected.Count $ignored $generated.Count)
        }
        if ($extras) { Write-Log (T 'Installed extras: {0}' ($extras.Name -join ', ')) }
        foreach ($extra in $extras) {
            $gone = @($extra.Files | Where-Object { -not $actual.Contains($_.Path) }).Count
            if ($gone) { Write-LogWarning (T '{0} is incomplete: {1} of its {2} files are missing. Install or uninstall it again.' $extra.Name $gone (@($extra.Files).Count)) }
        }

        $remaining = $unexpected.Count
        $FileCount.Unexpected = $remaining
        $toMove = $unexpected + $generated
        if ($Cleanup -and $toMove.Count -gt 0) {
            # Gothic II shares many of these file names, so the limit has to be high
            $present = @($expected | Where-Object { $actual.Contains($_) }).Count
            if ($present -lt $expected.Count * 0.75) {
                throw (T 'Too many expected files are missing, so this may not be Archolos. Check the game directory, or verify the game files in Steam first. Cleanup was skipped.')
            }
            # One question for all files: a line per file would be unreadable with -WhatIf
            if ($PSCmdlet.ShouldProcess($GameDir, "Move $($toMove.Count) files to $BackupDir")) {
                foreach ($path in $toMove) {
                    Backup-GameFile $path 'unexpected' -Move
                    Add-LogLine "MOVED      $path"
                    Remove-EmptyDir ([IO.Path]::GetDirectoryName((Join-Path $GameDir $path)))
                }
                $remaining = 0
                Write-Log (T 'Moved {0} files out of the game directory' $toMove.Count) -ForegroundColor Green
            }
        }

        if ($missing) { Write-Log (T 'To get missing files back, run ''Verify integrity of game files'' in Steam.') }
        # The steps say themselves what comes next
        $blocked = @($missing | Where-Object { $_ -in $ExcludedFiles })
        if ($blocked -and -not $Steps) {
            Write-Hint (T 'Windows Defender may have removed {0}. To stop that (step 3),' ($blocked -join ', ')) 'Steps'
        }
        if ($remaining -gt 0 -and -not $Cleanup -and -not $Steps) {
            Write-Hint (T 'To move unexpected files out, close the game and') 'Cleanup'
            if (-not $Menu) { Write-Log (T 'To preview it, add -WhatIf to that command.') }
        }
        if ($missing.Count + $remaining -gt 0) { return $false }
        Write-Log (T 'OK: no missing or unexpected files.') -ForegroundColor Green
        if (-not $options) { Write-Hint (T 'If the game still has problems, go through the recommended setup from its authors. To start it,') 'Steps' }
        return $true
    }

    # Starts the script again with these options, and with the folders and exceptions of this run.
    function Start-Choice([hashtable]$Choice) {
        foreach ($name in $Given.Keys) { Set-Variable $name $Given[$name] }
        foreach ($name in $Choice.Keys) { Set-Variable $name $Choice[$name] }
        & $Body -FromMenu
    }

    # Shows a list of menu items. Returns the picked one, or nothing for Enter.
    function Select-MenuItem($Items, [string[]]$Names, [string]$Title, [string]$Question) {
        Write-Host "`n$Title"
        for ($i = 0; $i -lt $Names.Count; $i++) {
            Write-Host ('{0,3}. {1}' -f ($i + 1), (T $Items[$Names[$i]]))
        }
        $number = Read-Choice $Question $Names.Count
        if ($number) { return $Names[$number - 1] }
    }

    # Shows the menu until the user closes it. Returns the exit code of the last run.
    function Start-Menu([int]$LastResult) {
        :menu while ($true) {
            $item = Select-MenuItem $MenuItems @($MenuItems.Keys) (T 'What do you want to do?') (T 'Number, or Enter to close')
            if (-not $item) { return $LastResult }
            if ($item -eq 'More') {
                $dir = if ($Given.GameDir) { $Given.GameDir } else { $GameDir }
                $names = @($MoreItems.Keys | Where-Object { $_ -ne 'RestoreSystem' -or (Test-SystemZip $dir) })
                $item = Select-MenuItem $MoreItems $names (T 'More options:') (T 'Number, or Enter to go back')
                if (-not $item) { continue menu }
                if ($item -eq 'ScriptLanguage') { Select-ScriptLanguage; continue menu }
            }

            $choice = @{ $item = $true }
            switch ($item) {
                'Check' { $choice = @{} }
                'Cleanup' {
                    if (-not (Read-YesNo (T 'This moves all unexpected files to a backup folder next to the game, also mods you added yourself. Go on?'))) { continue menu }
                }
                'Uninstall' { $choice.Uninstall = '?' }
                'RestoreSystem' {
                    if (-not (Read-YesNo (T 'This replaces files in System with the ones in system.zip. The replaced files go to a backup folder. Go on?'))) { continue menu }
                }
                'GameDir' {
                    $path = "$(Read-Answer (T 'Full path of the game folder'))".Trim(' "''')
                    if (-not $path) { continue menu }
                    $Given.GameDir = $path
                    $choice = @{}
                }
            }
            Write-Host ''
            $LastResult = Start-Choice $choice
        }
    }

    # ---- Start ----

    if ($Help -or ($Unknown -match '^(--?|/)?(help|h|\?)$')) { Write-Host $HelpText; return 0 }
    # The words after these options. They are optional, which PowerShell has no option type for.
    $words = ''
    if ($Language -or $RecommendedExtras -or $Plugins -or $Renderer -or $RendererPlugins) { $words = $Unknown -join ' '; $Unknown = $null }
    if ($Unknown) {
        Write-Host "ERROR: Unknown option: $($Unknown -join ' '). Run with -Help to see the options." -ForegroundColor Red
        return 2
    }
    # Web requests work differently in PowerShell 7
    if ($PSVersionTable.PSVersion.Major -ne 5) {
        Write-Host "ERROR: This is PowerShell $($PSVersionTable.PSVersion), but the script needs Windows PowerShell 5.1, which is part of Windows. Open `"Windows PowerShell`" from the Start menu and run the script there." -ForegroundColor Red
        return 2
    }

    # Paths as the user gave them, for repeating them in hints
    $Given = @{ GameDir = $GameDir; SteamDir = $SteamDir; ListFile = $ListFile; LogFile = $LogFile; ScriptLanguage = $ScriptLanguage }
    # "powershell -File" passes a comma-separated list as one text
    function Split-List([string[]]$List) { $List | ForEach-Object { "$_".Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ } }
    $Ignore = @(Split-List $Ignore)
    $Uninstall = @(Split-List $Uninstall)
    $BackupDir = $null
    $DownloadDir = Join-Path ([IO.Path]::GetTempPath()) ('archolos-download-' + [guid]::NewGuid().ToString('N'))
    try {
        if (-not $PSScriptRoot) { [void][IO.Directory]::CreateDirectory($DataDir) }
        if (-not $ListFile) { $ListFile = Join-Path $DataDir 'archolos-files.txt' }
        if (-not $LogFile) { $LogFile = Join-Path $DataDir 'ArcholosTroubleshooting.log' }
        $ListFile = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($ListFile)
        $LogFile = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($LogFile)

        $options = @('UpdateList', 'Cleanup', 'RestoreSystem', 'Steps', 'RecommendedExtras', 'Language', 'Plugins', 'Renderer', 'RendererPlugins', 'UnpackTo', 'Uninstall', 'WhatIfPreference' |
                Where-Object { Get-Variable $_ -ValueOnly } | ForEach-Object { '-' + $_.Replace('Preference', '') })
        if ($RendererPlugins) { $Renderer = $true }    # the same, with one more question
        Add-LogLine "=== Run started $($options -join ' ')".TrimEnd()
        # The menu needs someone at the keyboard
        $redirected = [Console]::IsInputRedirected -or [Console]::IsOutputRedirected
        $Menu = $FromMenu -or -not ($options -or $redirected)
        if (-not $FromMenu) {
            $guess = if ($ScriptLanguage) { @{ Lang = Resolve-Language $ScriptLanguage $ScriptLanguages } } else { Get-LanguageGuess }
            Set-ScriptLanguage $guess.Lang
            if ($Menu -and -not $ScriptLanguage) { Select-ScriptLanguage $guess.Reason; Write-Host '' }
        }

        if ($Language -or $Steps) {
            if ($options.Count -gt 1) { throw "Run $($options[0]) on its own." }
            # Also useful before the game is installed
            try { $GameDir = Resolve-GameDir } catch { Write-LogWarning $_.Exception.Message; $GameDir = '' }
            $BackupDir = Get-BackupDir
            if ($Steps) { Show-Step } else { Show-LanguageAdvice $words }
            return 0
        }
        if ($Plugins -and $Renderer) { throw 'Run -Plugins and -Renderer one after the other.' }
        if ($RecommendedExtras -and ($Plugins -or $Renderer)) { throw 'Run -RecommendedExtras without -Plugins and -Renderer.' }
        if ($UnpackTo) {
            if (-not $Renderer -or ($options | Where-Object { $_ -notin '-Renderer', '-UnpackTo', '-WhatIf' })) { throw 'Use -UnpackTo together with -Renderer, and without other options.' }
            $UnpackTo = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($UnpackTo)
            Expand-Renderer
            return 0
        }
        $GameDir = Resolve-GameDir
        $BackupDir = Get-BackupDir

        if ($UpdateList) {
            if ($options.Count -gt 1) { throw 'Run -UpdateList on its own.' }
            Update-FileList
            return 0
        }
        $picked = @(if ($Plugins) { Select-Plugin $words })
        if ($RecommendedExtras) {
            $choice = Select-RecommendedExtra $words
            $picked = $choice.Plugins
            $Renderer = $choice.Renderer
            $words = 'none'    # the renderer without its optional plugins, and without asking again
        }
        if (($Plugins -or $RecommendedExtras) -and -not $picked -and -not $Renderer) { Write-Log (T 'Nothing was installed.'); return 0 }
        $changes = $Cleanup -or $RestoreSystem -or $Plugins -or $Renderer -or $Uninstall
        if ($changes -and -not $WhatIfPreference -and (Get-Process -Name 'Gothic2' -ErrorAction SilentlyContinue)) {
            throw (T 'Gothic2.exe is running. Close the game and try again. Nothing was changed.')
        }
        if ($WhatIfPreference -and -not $changes) {
            Write-LogWarning '-WhatIf does nothing on its own. Use it together with an option that changes files, such as -Cleanup.'
        }
        Show-LanguageWarning
        $system = Join-Path $GameDir 'System'
        if (Test-Path -LiteralPath $system) { Show-RuntimeWarning 'game' (Get-ChildItem -LiteralPath $system -Filter '*.dll' -File).FullName }
        Confirm-FileList
        if ($Uninstall) { Uninstall-Extra $Uninstall }
        if ($RestoreSystem) { Restore-SystemDir }
        $failed = $null
        # The renderer does not need the plugins, so it is installed even if one of them failed
        if ($picked) { try { Install-Plugin $picked } catch { if (-not $Renderer) { throw }; $failed = $_ } }
        if ($Renderer) { Install-Renderer $words }
        if ($failed) { throw $failed }
        $result = if (Test-GameFile) { 0 } else { 1 }
        if ($Menu -and -not $options) { Save-SystemDir }
    }
    catch {
        Write-Log (T 'ERROR: {0}' $_.Exception.Message) -ForegroundColor Red
        $result = 2
    }
    finally {
        try { if (Test-Path -LiteralPath $DownloadDir) { Remove-Item -LiteralPath $DownloadDir -Recurse -Force -WhatIf:$false -Confirm:$false } }
        catch { Write-LogWarning (T 'Could not delete the temporary folder {0}: {1}' $DownloadDir $_.Exception.Message) }
    }
    if ($BackupDir -and (Test-Path -LiteralPath $BackupDir)) { Write-Log (T 'Backup: {0}' $BackupDir) }
    if ($Menu -and -not $FromMenu) { $result = Start-Menu $result }
    return $result
}
# Only as a file: in a remote run, exit would close the user's window.
if ($PSCommandPath) { exit $LASTEXITCODE }
