<#
.SYNOPSIS
    Troubleshooting script for the Steam and GOG versions of The Chronicles Of Myrtana: Archolos.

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
    [switch]$PluginConfig,
    [switch]$Renderer,
    [switch]$RendererPlugins,
    [switch]$Tools,
    [switch]$Compatibility,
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
    param([switch]$FROM_MENU)    # the menu starts this block again, with the chosen option set
    $BODY = $MyInvocation.MyCommand.ScriptBlock
    $ErrorActionPreference = 'Stop'
    Set-StrictMode -Off    # a remote run would take it over from the user's session

    # How to read this script: names in CAPITALS are global. They are set in the next four parts (values, help,
    # options, state) or under "Start" at the end. Functions read them and never set them. They only change
    # what is in the tables under "State". All other variables belong to the function they are in, and a
    # function gets them as parameters. The self-test checks this. To see all parts, search for "# ----"
    # (functions) and "# ====" (everything else). A run begins under "Start".

    # ==== Values: this script ====

    # Address of the folder that this script and archolos-plugins.json are hosted in, without a slash at
    # the end. For GitHub, use raw.githubusercontent.com. Empty: not hosted yet.
    $BASE_URL = 'https://made-by-hry.github.io/Gothic-Stash/assets/sources/archolos_troubleshooting'
    $SCRIPT_URL = if ($BASE_URL) { "$BASE_URL/ArcholosTroubleshooting.ps1" }    # for the hints of a remote run

    # Names of the files that the script writes. The first two are in the data folder, and -ListFile and
    # -LogFile replace them. The last one is in the game folder and says which extras are installed.
    $DEFAULT_LIST_FILE = 'archolos-files.txt'
    $DEFAULT_LOG_FILE = 'ArcholosTroubleshooting.log'
    $RECORD_FILE = 'archolos-troubleshooting.json'

    # Languages of this script. The texts are in $TEXT_FOLDER next to it, as <Id>.json. English is in the
    # script itself. It is also used for texts that a file does not have.
    $TEXT_FOLDER = 'archolos-texts'
    $SCRIPT_LANGUAGES = @(
        [PSCustomObject]@{ Id = 'en'; Name = 'English'; OwnName = 'English' }
        [PSCustomObject]@{ Id = 'pl'; Name = 'Polish'; OwnName = 'Polski' }
        [PSCustomObject]@{ Id = 'de'; Name = 'German'; OwnName = 'Deutsch' }
    )

    # The list of Union plugins. It is kept next to this script, so that players do not load the
    # Sefaris page. notes\scripts\update-plugins.ps1 updates it. Plugins with "recommended": true are
    # listed last, next to the question. Use it only for plugins that were tested with Archolos.
    $PLUGIN_FILE = 'archolos-plugins.json'

    # ==== Values: the check of the game files ====

    # Findings to leave out of the report, both MISSING and UNEXPECTED. -Cleanup skips them too.
    # -Ignore adds to this list. One quoted path per line, relative to the game directory, as the report prints it.
    # Case is ignored. * and ? are wildcards, and * also matches subfolders.
    $IGNORED_WARNINGS = @(
        # This script and its files, only when they are directly in the game directory
        'ArcholosTroubleshooting.ps1'
        'README.md'
        $DEFAULT_LIST_FILE
        $DEFAULT_LOG_FILE
        $RECORD_FILE
        $PLUGIN_FILE
        "$TEXT_FOLDER\*"
        # Saved games: keep this entry, or -Cleanup will move your saves
        'saves*\*'
        # Named in Steam's launch options but not part of the depots
        'System\TheChroniclesOfMyrtana.ini'
        # Your settings for the DirectX 11 renderer. They stay when it is removed, for the next installation
        'System\GD3D11\UserSettings.ini'
        # The same for the tools. These files are not on record if they were there before the installation
        'System\GRawInput.ini'
        'System\dxvk.conf'
        'System\legacyaltrenderer.ini'    # what was picked in the window of the LegacyAltRenderer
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
    $GENERATED_FILES = @(
        'Data\$Templates$\*'    # plugins unpacked by Union
        '*.log'
        '*.rpt'
        'System\Log.txt'
        'System\MSSSOFT.M3D'
        '*.dxvk-cache'    # from DXVK before version 2.7, also the one in the LegacyAltRenderer
        'desktop.ini'    # from Windows: how it shows a folder
        '*\desktop.ini'
    )

    # A cleanup needs this share of the expected files, or the folder may not be Archolos. Gothic II has many
    # files with the same names, so it has to be high.
    $CLEANUP_MIN_SHARE = 0.75

    # On screen, a folder with more findings than this becomes one line. A subfolder is deeper than "System\".
    $MAX_LINES_FOLDER = 25
    $MAX_LINES_SUBFOLDER = 10

    # ==== Values: the game on Steam and GOG ====

    $APP_ID = '1467450'    # on Steam
    $INSTALL_DIR_NAME = 'TheChroniclesOfMyrtana'
    # Files that Archolos has and Gothic II does not. Two, so one missing file doesn't hide the game.
    $GAME_MARKERS = 'Data\KM_Scripts.mod', 'System\KmLib.dll'

    # Languages of the game: Steam's name, the depot with the files, and the branches that had files
    # on $GAME_LANGUAGES_DATE. -Language asks Steam for the current state and uses this if that fails.
    $STEAM_INFO_URL = 'https://api.steamcmd.net/v1/info/' + $APP_ID
    $GAME_LANGUAGES_DATE = '2026-12-22'
    $GAME_LANGUAGES = @(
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
    $OLD_BRANCH = 'v1.2.11'    # the last version before the 2.0 update, offered for languages that 2.0 lacks

    # The GOG version. It has other files than the one from Steam, so Steam's list must never be used for
    # it. GOG publishes a list for every version: first the versions, then data files named by their MD5.
    $GOG_ID = '1565201708'
    $GOG_BUILDS_URL = 'https://content-system.gog.com/products/' + $GOG_ID + '/os/windows/builds?generation=2'
    $GOG_DATA_URL = 'https://gog-cdn-fastly.gog.com/content-system/v2/meta/'
    # GOG only lists some versions. For the others, a check uses the list for the newest one. It has this mark
    # in its first lines, and no files are moved with it. After so many days, the script gets it again.
    $GOG_NEWEST_MARK = ', instead the newest version: '
    $GOG_NEWEST_DAYS = 1
    $GOG_LANGUAGES = [ordered]@{ 'pl-PL' = 'Polish'; 'en-US' = 'English'; 'de-DE' = 'German'; 'cs-CZ' = 'Czech'; 'hu-HU' = 'Hungarian' }
    # What GOG Galaxy and GOG's installer add to the game folder. For the GOG version, these are exceptions.
    $GOG_FILES = 'goggame-*', 'gog.ico', 'goglog.ini', 'support.ico', 'project.json', 'unins*', '*.lnk', '__redist\*', '__support\*'

    # ==== Values: plugins, renderers, tools and HRY's settings ====

    # The renderers to choose from. The first one is what HRY recommends. Always the newest release by date,
    # also if it is marked as a test version, and only what is in its zip.
    #   NotDx11   does not use DirectX 11, so DXVK and UserSettings.ini are of no use for it. It has to be last.
    $RENDERERS = @(
        [PSCustomObject]@{ Name = 'GD3D11-RB'; Repository = 'Rebrond/GD3D11-RB'; About = 'DirectX 11 renderer by Rebrond. The author says that AI tools helped to make the changes' }
        [PSCustomObject]@{ Name = 'GD3D11-SaiyansKing'; Repository = 'SaiyansKing/GD3D11'; About = 'By SaiyansKing. GD3D11-RB is based on it' }
        [PSCustomObject]@{ Name = 'GD3D11-kirides'; Repository = 'kirides/GD3D11'; About = 'By kirides. Since December 22, 2026, it has a workaround for a crash when saving in Archolos 2.0' }
        [PSCustomObject]@{ Name = 'GD3D11-fyryNy'; Repository = 'fyryNy/GD3D11'; About = 'By fyryNy' }
        [PSCustomObject]@{ Name = 'LegacyAltRenderer'; Repository = 'SaiyansKing/Gothic-LegacyAltRenderer'; NotDx11 = $true; About = 'By SaiyansKing. Runs the game with DirectX 12, DirectX 9, Vulkan or OpenGL' }
    )
    $DX11_RENDERERS = @($RENDERERS | Where-Object { -not $_.NotDx11 }).Name
    $GITHUB_API_URL = 'https://api.github.com/repos/'
    $SKIPPED_ZIPS = 'debug|spacer'    # zips of a release for developers, or for the world editor Spacer
    $RENDERER_FILE = 'System\ddraw.dll'    # every renderer has it, also one that was not installed by this script

    # The versions of DXVK to choose from. A new one needs a newer graphics driver than an old one.
    #   Archive       takes the newest release with an archive of this name
    #   Tag, Sha256   exactly this release, and the checksum of its archive. GitHub has none for 1.10.3, so that
    #                 one is from Winetricks.
    # AMD's driver for the Radeon RX 400, RX 500 and Vega lacks something that DXVK needs since version 2.7.
    $DXVK_VERSIONS = @(
        [PSCustomObject]@{ Version = '3'; Archive = '^dxvk-3\.[\d.]+\.tar\.gz\z'
            About = 'Newest release. Needs Vulkan 1.4. For the Radeon RX 5000 and 6000, its authors recommend version 2' }
        [PSCustomObject]@{ Version = '2.7.1'; Tag = 'v2.7.1'; Sha256 = 'd85ce7c79f57ecd765aaa1b9e7007cb875e6fde9f6d331df799bce73d513ce87'
            About = 'Needs Vulkan 1.3. Also for the Radeon RX 5000 and 6000, but not for the RX 400, RX 500 and Vega' }
        [PSCustomObject]@{ Version = '2.6.2'; Tag = 'v2.6.2'; Sha256 = '17761876556afd55736cb895d184f5a1c55d43350f1b1e3b129f8d28706d7992'
            About = 'Needs Vulkan 1.3. Also for the Radeon RX 400, RX 500 and Vega' }
        [PSCustomObject]@{ Version = '1.10.3'; Tag = 'v1.10.3'; Sha256 = '8d1a3c912761b450c879f98478ae64f6f6639e40ce6848170a0f6b8596fd53c6'
            About = 'Needs Vulkan 1.1. For older graphics cards and drivers' }
    )

    # Tools that HRY recommends. They are not Union plugins. Always the newest release by date.
    #   InExtras        also a part of HRY's recommended extras (menu item 3)
    #   NeedsRenderer   only of use together with a DirectX 11 renderer
    #   Versions        the player picks one of these. What it says about the release counts instead of the rest
    #   Archive, Files  for a release that is a .tar.gz: the name of the archive, and the files to take from it,
    #                   which go into System. Without them, it is a zip with the folders Data and System.
    $TOOL_LIST = @(
        [PSCustomObject]@{ Name = 'GRawInput'; Repository = 'SaiyansKing/GRawInput'; InExtras = $true; About = 'Takes mouse and keyboard input directly from Windows. Helps with fast mice, Alt+Tab and overlays' }
        [PSCustomObject]@{ Name = 'DXVK'; Repository = 'doitsujin/dxvk'; NeedsRenderer = $true; Versions = $DXVK_VERSIONS; Archive = '^dxvk-\d[\w.]*\.tar\.gz\z'; Files = 'x32/d3d11.dll', 'x32/dxgi.dll'
            About = 'Runs a DirectX 11 renderer through Vulkan. Usually best for AMD graphics cards. Needs a renderer and does not work on every PC' }
    )

    # The only places in the game where plugins, renderers and tools may put files: these folders, and in Data
    # these archives of the renderers and of GRawInput. So no download can replace an archive of the game.
    $EXTRA_FOLDERS = 'Data\Plugins', 'System'
    $EXTRA_ARCHIVES = '^Data\\(GD3D11[\w-]*|Union_Raw_Input)\.vdf\z'

    # HRY's settings: the same files that the config page of the website uses.
    $CONFIG_URL = 'https://made-by-hry.github.io/Gothic-Stash/assets/sources/'

    # The base settings: a safe starting point with a resolution of 1920x1080, which the player can change in
    # the game. They replace these files as a whole. A file without its Section is damaged. $VARIANT_FILE has
    # the values that depend on the language. The player picks one, and the one of the game is recommended.
    $VARIANT_FILE = 'archolos_variants.json'
    $BASE_CONFIGS = @(
        [PSCustomObject]@{ Path = 'System\Gothic.ini'; File = 'archolos/system/gothic.ini'; Section = 'GAME' }
        [PSCustomObject]@{ Path = 'System\SystemPack.ini'; File = 'archolos/system/systempack.ini'; Section = 'PARAMETERS' }
        [PSCustomObject]@{ Path = 'System\GD3D11\UserSettings.ini'; File = 'archolos/system/GD3D11/UserSettings.ini'; Section = 'Display' }
    )

    # The settings for Union plugins. Each file is for one section of Gothic.ini. TurnOn is a setting that gets
    # 1 instead of the 0 in the file, because picking zGamepad on the config page turns it on too.
    $PLUGIN_CONFIGS = @(
        [PSCustomObject]@{ Name = 'zUtilities'; File = 'archolos_plugins/zutilities.ini'; Section = 'ZUTILITIES' }
        [PSCustomObject]@{ Name = 'Union_QuickLoot'; File = 'archolos_plugins/quickloot.ini'; Section = 'UNION_QUICKLOOT' }
        [PSCustomObject]@{ Name = 'Union_MarvinHelper'; File = 'archolos_plugins/marvinhelper.ini'; Section = 'UNION_MARVINHELPER' }
        [PSCustomObject]@{ Name = 'zGamePad'; File = 'archolos_plugins/zgamepad.ini'; Section = 'ZGAMEPAD'; TurnOn = 'Enabled' }
    )

    # ==== Values: the steps of the game's authors ====

    # All versions of the Visual C++ runtime in one package. -Steps can start it with admin rights, so it
    # is fixed to one version by the SHA-256 that its author and GitHub give. Change all three together.
    $RUNTIME_URL = 'https://github.com/abbodi1406/vcredist/releases/tag/v0.107.0'
    $RUNTIME_FILE = 'VisualCppRedist_AIO_x86_x64.exe'
    $RUNTIME_SHA256 = '1990ebb978d80b7a2abdd76fa6562f5969e39b775dc4a846ca9398a354d27b6b'

    # What the Union installer puts into the game. Archolos has its own files with all of these names,
    # so only their content shows whether someone installed Union over them.
    $UNION_FILES = 'Data\Union.vdf', 'System\msvcp100.dll', 'System\msvcr100.dll', 'System\Shw32.dll',
        'System\stdhost.exe', 'System\Union.patch', 'System\Vdfs32g.dll'

    # The game's program files, which -Steps offers to exclude in Windows Defender instead of the whole
    # folder. The plugins are part of Archolos: the game unpacks them to Data\$Templates$ when it starts. In
    # System they count only if Steam installed them there.
    $EXCLUDED_FILES = 'System\Gothic2.exe', 'System\KmLib.dll'
    $EXCLUDED_PLUGINS = 'GOTHICENGINEIMPROVELOADSPEED.DLL', 'ZCREDITS.DLL', 'ZLOCALIZEDLOGENTRIES.DLL', 'ZVIDEOSUBTITLES.DLL'
    # In the log, followed by the path. Do not change it, or the script does not understand old logs any more.
    $EXCLUDED_TEXT = 'OK: Excluded in Windows Defender: '

    # ==== Values: DEP and High DPI ====

    # Where Windows keeps its compatibility settings, for each user and for the whole PC. A value has the path
    # of a program as its name, and words such as these two. The installer of Union sets both of them.
    $COMPAT_KEY = 'Software\Microsoft\Windows NT\CurrentVersion\AppCompatFlags\Layers'
    $COMPAT_NO_DEP = 'DisableNXShowUI'
    $COMPAT_HIGH_DPI = 'HighDpiAware'

    # ==== Values: internet ====

    # The only addresses that the script talks to. Invoke-Web refuses all others, also if a server sends the
    # request on to one. Each has a slash at the end, or "https://github.com.example.org" would count as GitHub.
    $WEB_SOURCES = @(
        "$BASE_URL/"                                        # translations and list of plugins
        $CONFIG_URL
        'https://api.steamcmd.net/v1/info/'                 # current languages on Steam
        'https://content-system.gog.com/products/'          # versions of the GOG version, and next its files
        'https://gog-cdn-fastly.gog.com/content-system/'
        'https://storage.sefaris.eu/'                       # plugins
        'https://api.github.com/'                           # releases of renderers and tools
        'https://github.com/'                               # plugins, renderers, tools and the runtime
        'https://objects.githubusercontent.com/'            # where GitHub keeps release files
        'https://release-assets.githubusercontent.com/'
    )
    $WEB_TIMEOUT = 20    # seconds for lists and texts, and next for files
    $DOWNLOAD_TIMEOUT = 120

    # ==== Values: menu ====

    # The menu: option and text. Hints refer to the items by their position. Keep the first menu this short,
    # everything else goes into the second one. Cleanup is only shown if there are unexpected files, and
    # RestoreSystem if there is a system.zip. So they have to be the last ones, or the numbers would change.
    $MENU_ITEMS = [ordered]@{
        Check             = 'Check the game files'
        Steps             = "Recommended setup from the game's authors, step by step"
        RecommendedExtras = "HRY's recommended extras: plugins, DirectX 11 renderer and settings"
        More              = 'More options: languages, other plugins, tools, uninstall'
        Cleanup           = 'Move unexpected files out of the game folder'
    }
    $MORE_ITEMS = [ordered]@{
        Language        = 'Languages of the game, and how to switch'
        Plugins         = 'Install or update Union plugins'
        PluginConfig    = "HRY's settings for plugins, in Gothic.ini"
        Renderer        = 'Install, update or change the renderer: DirectX 11 or an alternative'
        RendererPlugins = 'Install or update GD3D11-RB, and choose from its optional plugins'
        Tools           = 'Install or update tools: GRawInput and DXVK'
        Uninstall       = 'Remove plugins, tools or the renderer'
        GameDir         = 'Choose another game folder'
        ScriptLanguage  = 'Language of this script'
        Compatibility   = 'DEP and High DPI, if the game crashes or looks blurry'
        RestoreSystem   = 'Restore the System folder from your system.zip'
    }

    # ==== Help ====

    $HELP_TEXT = @'
Troubleshooting script for the Steam and GOG versions of The Chronicles Of Myrtana: Archolos.

Without options, compares the game directory with the list of files it should have, then shows a
menu with everything else. The check changes nothing, and it only compares names, not file
contents. If the list is missing or was made for another game version or language, the script
first makes one from Steam's data on this PC. For the GOG version, it asks before it downloads the
list from GOG. If GOG has none for the installed version, the check uses the one for the newest
version, and no files are moved. There is no menu if the input or output is redirected.
The check also says if Gothic.ini, SystemPack.ini or the renderer's UserSettings.ini can't be
changed, because then a new resolution, for example, does not stay. With the menu, it offers to
turn read-only off.

-Cleanup          Also moves every UNEXPECTED file out of the game directory, and the files the
                  game creates when it runs. Exceptions stay where they are.
-RestoreSystem    Before the check, unpacks the top-level System folder of system.zip, found
                  in the game directory, over the current one. Files not in the zip are kept.
                  Without a system.zip, the check in the menu offers to make one.
-WhatIf           Together with the options above: shows what they would do without doing it.
-Ignore <paths>   Exceptions: files that are not reported and not moved. Separate them with
                  commas and write them as in the report. * and ? are wildcards, and * also
                  matches subfolders. Saves and archives are always exceptions. The full list is
                  $IGNORED_WARNINGS, near the top of the script.
-Steps            The recommended setup from the game's authors, step by step. It says what it finds
                  on this PC and offers to help. It changes nothing without a yes. Before the steps
                  that change the whole PC, it asks whether the game works already. The Windows
                  Defender exclusions and the Visual C++ runtime need admin rights. The authors
                  recommend a full reinstall, which you do yourself in Steam. As an alternative, the
                  script moves files that are not from Steam to the backup folder and lets Steam
                  verify the rest.
-RecommendedExtras [all or settings]
                  Installs or updates what HRY recommends for playing: the recommended Union plugins,
                  the mouse tool GRawInput, the DirectX 11 renderer and HRY's base settings. They are
                  not from the game's authors. Shows the list and asks which of them. "all" and
                  "settings" skip that.
                  The base settings are a safe starting point with a resolution of 1920x1080. They
                  replace Gothic.ini, SystemPack.ini and the renderer's UserSettings.ini. The script
                  asks before that, and for which language: Polish, English or German. The old files
                  go to the backup folder. Without them, it offers HRY's settings for the plugins and
                  the renderer.
-Language [name]  Shows which languages Steam has on which branch, and how to switch. Without a
                  name, shows the list and asks. Needs internet for current data.
-Plugins [names]  Installs or updates Union plugins from sefaris.eu, in Data\Plugins. Separate several
                  names with commas. Without a name, shows a list to pick from, with the
                  recommended ones at the end. The others were not tested with Archolos.
                  "recommended" or "rec" stands for all recommended ones.
-PluginConfig [names]
                  Puts HRY's settings for Union plugins into System\Gothic.ini. They are from HRY's website,
                  for zUtilities, Union_QuickLoot, Union_MarvinHelper and zGamePad. Without a name, shows
                  the list and asks. "all" stands for all installed ones. If your own settings are
                  different, it shows them and asks before it replaces them.
-Renderer [name]  Installs or updates a DirectX 11 renderer. Always the newest release, also if it is a
                  test version. Without a name, shows the list and asks. HRY recommends RB. The others
                  are SaiyansKing, kirides and fyryNy. If none of them works, LegacyAltRenderer is an
                  alternative without DirectX 11. HRY recommends to pick DirectX12 in its window. Only
                  one renderer can be installed, so it replaces another one.
-RendererPlugins [names]
                  Installs or updates GD3D11-RB, and lets you choose from its optional plugins. To
                  skip the questions, add their names, "all" or "none".
-Tools [names]    Installs or updates tools that HRY recommends. Without a name, shows the list and asks.
                  GRawInput takes mouse and keyboard input directly from Windows. DXVK runs a DirectX 11
                  renderer through Vulkan, which is usually best for AMD graphics cards. The script warns
                  if there is no renderer, then shows the graphics cards of this PC and asks for the
                  version. To skip that question, add it to the name: DXVK-3 is the newest release for
                  drivers with Vulkan 1.4, DXVK-2.7.1 and DXVK-2.6.2 are for 1.3, and DXVK-1.10.3 for 1.1.
-Compatibility    Shows whether Windows runs Gothic2.exe with DEP, a memory protection that can stop old
                  games with "Access Violation", and whether it enlarges the game, which can make it
                  blurry (High DPI). Offers to change it if that helps, only for this program and this
                  Windows user, without admin rights. Run it again to undo it.
-UnpackTo <path>  Together with -Renderer: only unpacks the renderer to a new folder in this one.
                  The game is not changed. Without a name, it is GD3D11-RB.
-Uninstall <name> Removes extras that this script installed and puts back the files they replaced.
                  Separate several names with commas, or use "all".
-UpdateList       Only makes the list again, from the depot manifests that Steam cached for the
                  installed version and language. For the GOG version, downloads it from GOG.
-GameDir <path>   Game directory. Default: the folder this script is in or the current folder,
                  if the game is there, else the Steam install, else the GOG install.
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
    .\ArcholosTroubleshooting.ps1 -PluginConfig all
    .\ArcholosTroubleshooting.ps1 -Renderer
    .\ArcholosTroubleshooting.ps1 -Renderer SaiyansKing
    .\ArcholosTroubleshooting.ps1 -Tools DXVK
    .\ArcholosTroubleshooting.ps1 -GameDir 'D:\SteamLibrary\steamapps\common\TheChroniclesOfMyrtana'
'@

    # ==== Options ====

    # The options of the command line, under the names that the rest of the script uses. Options with one word
    # need no line, because PowerShell ignores case: $CLEANUP is -Cleanup.
    $GAME_DIR = $GameDir    # under "Start", it becomes the full path of the game that was found
    $STEAM_DIR = $SteamDir
    $LIST_FILE = $ListFile
    $LOG_FILE = $LogFile
    $SCRIPT_LANGUAGE = $ScriptLanguage
    $UPDATE_LIST = $UpdateList
    $RESTORE_SYSTEM = $RestoreSystem
    $RECOMMENDED_EXTRAS = $RecommendedExtras
    $PLUGIN_CONFIG = $PluginConfig
    $RENDERER_PLUGINS = $RendererPlugins
    $UNPACK_TO = $UnpackTo

    # ==== State ====

    # Set once under "Start"
    $DATA_DIR = if ($PSScriptRoot) { $PSScriptRoot } else { Join-Path $env:LOCALAPPDATA 'ArcholosTroubleshooting' }
    $DOWNLOAD_DIR = Join-Path ([IO.Path]::GetTempPath()) ('archolos-download-' + [guid]::NewGuid().ToString('N'))    # removed at the end
    $BACKUP_DIR = ''        # a new folder for every run. It is only created when a file goes into it
    $OPTIONS = @()          # the options of this run that do something, such as "-Cleanup"
    $OPTION_WORDS = ''      # the words after an option, such as the names after -Plugins
    $MENU = $false          # whether there is a menu, for hints that name its items
    $EXIT_CODE = 2

    # Tables, because functions change what is in them. "$script:" is not possible: with "irm <url> | iex",
    # that would be the session of the user.
    $LOG_STATE = @{ Failed = $false }
    $WARNED = @{ Runtime = [version]'0.0' }    # the runtime that this run has warned about
    if (-not $FROM_MENU) {
        # These stay the same until the menu is closed
        $FILE_COUNT = @{ Unexpected = 0; Created = 0 }    # of the last check. Created: by the game
        $ASKED = @{}    # game folders for which Save-SystemDir has asked, or for which the list from GOG was refused
        # Texts: English text and translation. English: the other way round, with the values filled in.
        $SPEECH = @{ Lang = $null; Texts = New-Object Collections.Hashtable; English = New-Object Collections.Hashtable }
    }

    # ---- Language of this script ----

    # Returns the text in the player's language, with the values in place of {0}, {1} and so on. Spaces at
    # the start stay. Everything that a player can see has to go through this. English on purpose: the help,
    # errors in the use of options, details about damaged files, and lines that are only in the log.
    # The self-test looks for Get-Text '...' in this file, so give the text as it is and not in a variable.
    function Get-Text([string]$Text) {
        $key = $Text.TrimStart(' ')
        $english = $key
        $local = [string]$SPEECH.Texts[$key]
        if (-not $local) { $local = $key }
        if ($args.Count) {
            $english = $key -f @($args | ForEach-Object { Get-English "$_" })
            try { $local = $local -f $args } catch { $local = $english }
        }
        $SPEECH.English[$local] = $english
        return $Text.Substring(0, $Text.Length - $key.Length) + $local
    }

    # Returns the English version of a text from Get-Text. The log is in English, so that others can help with
    # it, and so that Get-SeenExclusion finds its lines. Spaces and a number like "1. " may come before the
    # text. Texts that are not from Get-Text stay as they are.
    function Get-English([string]$Text) {
        foreach ($start in '', '^ +', '^ *\d+\. ') {
            $rest = $Text -replace $start
            if ($SPEECH.English.ContainsKey($rest)) { return $Text.Substring(0, $Text.Length - $rest.Length) + $SPEECH.English[$rest] }
        }
        return $Text
    }

    # Changes to one of the $SCRIPT_LANGUAGES. A file next to this script fits its version, so it is
    # preferred to the hosted one.
    function Set-ScriptLanguage($Lang) {
        Add-LogLine "Language of this script: $($Lang.Name)"
        $SPEECH.Lang = $Lang
        $SPEECH.Texts = New-Object Collections.Hashtable
        if ($Lang.Id -eq 'en') { return }
        $file = "$TEXT_FOLDER/$($Lang.Id).json"
        try {
            $path = if ($PSScriptRoot) { Join-Path $PSScriptRoot $file }
            if ($path -and (Test-Path -LiteralPath $path)) { $json = [IO.File]::ReadAllText($path) }
            elseif ($BASE_URL) { $json = Read-WebText "$BASE_URL/$file" }
            else { throw "$($file.Replace('/', '\')) is not next to the script." }
            foreach ($text in ($json | ConvertFrom-Json).texts.PSObject.Properties) { $SPEECH.Texts[$text.Name] = $text.Value }
        }
        catch { Write-LogWarning "No $($Lang.Name) texts, so everything is in English. $($_.Exception.Message)" }
    }

    # Returns the one of the $SCRIPT_LANGUAGES that the game is in, or nothing.
    function Get-GameLanguage([string]$Dir) {
        $name = if (Test-GogGame $Dir) { (Get-GogInfo $Dir).Language } else { (Get-SteamChoice $Dir).Language }
        return $SCRIPT_LANGUAGES | Where-Object { $_.Name -eq $name }
    }

    # Sets the language of this script: the one from -ScriptLanguage, else the one of the game, else the one of
    # Windows, else English. If there is a menu, the player can then pick another one.
    function Initialize-ScriptLanguage {
        if ($SCRIPT_LANGUAGE) { Set-ScriptLanguage (Resolve-Language $SCRIPT_LANGUAGE $SCRIPT_LANGUAGES); return }
        $ofGame = Get-GameLanguage $(try { Resolve-GameDir } catch { })    # the game may not be installed yet
        $id = (Get-UICulture).TwoLetterISOLanguageName
        $ofWindows = $SCRIPT_LANGUAGES | Where-Object { $_.Id -eq $id }
        Set-ScriptLanguage $(if ($ofGame) { $ofGame } elseif ($ofWindows) { $ofWindows } else { $SCRIPT_LANGUAGES[0] })
        if (-not $MENU) { return }
        # Only now, because this text is in the language that was just set
        $reason = if ($ofGame) { Get-Text 'recommended, because your game is in this language' } elseif ($ofWindows) { Get-Text 'recommended, because your Windows is in this language' }
        Select-ScriptLanguage $reason
        Write-Host ''
    }

    # Lets the player pick the language of this script. The current one comes first, and Enter keeps it.
    function Select-ScriptLanguage([string]$Reason) {
        $list = @($SPEECH.Lang) + @($SCRIPT_LANGUAGES | Where-Object { $_.Id -ne $SPEECH.Lang.Id })
        Write-Host "`n$(Get-Text 'Language of this script'):"
        for ($i = 0; $i -lt $list.Count; $i++) {
            Write-Host "  $($i + 1). $($list[$i].OwnName)$(if ($Reason -and $i -eq 0) { " ($Reason)" })"
        }
        $number = Read-Choice (Get-Text 'Number, or Enter for 1') $list.Count
        if ($number -gt 1) { Set-ScriptLanguage $list[$number - 1] }
    }

    # ---- Screen, log and questions ----

    # Adds a line to the log, in English. A log that can't be written gives one warning and doesn't stop the run.
    function Add-LogLine([string]$Text) {
        if ($LOG_STATE.Failed) { return }
        try { [IO.File]::AppendAllText($LOG_FILE, "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')  $(Get-English $Text)`r`n") }
        catch {
            $LOG_STATE.Failed = $true
            Write-Warning (Get-Text 'Could not write the log: {0}' $_.Exception.Message)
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

    function Write-ReadWarning([string]$Path, $ErrorRecord) {
        Write-LogWarning (Get-Text 'Could not read {0}. A program is using it, or an antivirus blocks it: {1}' $Path ($ErrorRecord.Exception.GetBaseException().Message))
    }

    # Results of a step or a check
    function Write-Good([string]$Text) { Write-Log (Get-Text '   OK: {0}' $Text) -ForegroundColor Green }
    function Write-Bad([string]$Text) { Write-Log (Get-Text '   PROBLEM: {0}' $Text) -ForegroundColor Yellow }

    # Points to another option: its numbers if there is a menu, else the command. The text ends before "run:".
    function Write-Hint([string]$Text, [string]$Option) {
        if ($MENU) {
            $name = $Option.Split(' ')[0]
            $number = [array]::IndexOf(@($MENU_ITEMS.Keys), $(if ($MORE_ITEMS.Contains($name)) { 'More' } else { $name })) + 1
            if ($MORE_ITEMS.Contains($name)) { Write-Log (Get-Text '{0} choose {1} in the menu, then {2}.' $Text $number ([array]::IndexOf(@($MORE_ITEMS.Keys), $name) + 1)) -ForegroundColor Cyan }
            else { Write-Log (Get-Text '{0} choose {1} in the menu.' $Text $number) -ForegroundColor Cyan }
            return
        }
        Write-Log (Get-Text '{0} run:' $Text)
        Write-Log "    $(Get-RunCommand "-$Option")" -ForegroundColor Cyan
    }

    # Returns the command that runs this script again with the given options. The paths and exceptions
    # of this run are repeated, so the next run can't act on another folder or move an exception.
    function Get-RunCommand([string]$OptionText) {
        $command = if ($PSCommandPath) { "& $(ConvertTo-Quoted $PSCommandPath)" }
        elseif ($SCRIPT_URL) { "& ([scriptblock]::Create((irm $SCRIPT_URL)))" }
        else { Get-Text 'Run the script again with these options:' }
        foreach ($name in 'GameDir', 'SteamDir', 'ListFile', 'LogFile', 'ScriptLanguage') {
            $value = Get-Variable $name -ValueOnly    # as the user has typed it, and not $GAME_DIR and so on
            if ($value) { $OptionText += " -$name $(ConvertTo-Quoted $value)" }
        }
        if ($IGNORE) { $OptionText += ' -Ignore ' + (($IGNORE | ForEach-Object { ConvertTo-Quoted $_ }) -join ', ') }
        return "$command $OptionText"
    }

    # PowerShell also accepts curly quotes as quotes, so replacing ' alone is not enough
    function ConvertTo-Quoted([string]$Text) { return "'" + [Management.Automation.Language.CodeGeneration]::EscapeSingleQuotedStringContent($Text) + "'" }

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
            Write-Host (Get-Text 'Not in the list: {0}' $answer) -ForegroundColor Yellow
        }
    }

    # Asks until the answer is yes, no or Enter. Enter means the default. Yes needs someone at the keyboard, not
    # just the end of piped input. The first letter of "yes" in the player's language counts, and y always does.
    function Read-YesNo([string]$Question, [switch]$DefaultYes) {
        $y = (Get-Text 'y/n').Split('/')[0]
        $choices = if ($DefaultYes) { "[$($y.ToUpper())/n]" } else { "[$y/N]" }
        while ($true) {
            $answer = Read-Answer "$Question $choices"
            $letter = "$answer".Trim() -replace '(?s)^(.).*', '$1'
            if (-not $letter -or $letter -in 'y', $y, 'n') { break }
            Write-Host (Get-Text 'Not clear: {0}. Please type {1} or n.' $answer $y) -ForegroundColor Yellow
        }
        # Without a letter it is never yes, also if a damaged text has none for it
        $yes = ($letter -and $letter -in 'y', $y) -or ($DefaultYes -and $null -ne $answer -and -not $answer.Trim() -and -not [Console]::IsInputRedirected)
        Add-LogLine "$(Get-English $Question) $(if ($yes) { 'yes' } else { 'no' })"
        return $yes
    }

    # ---- Other programs ----

    # Opens a page in Steam or in Windows Security. Or starts a program with admin rights, for which Windows
    # asks the user, then waits and returns the exit code. Nothing else in this script may start a program:
    # the self-test replaces this function.
    function Start-Program([string]$File, [string]$Arguments, [switch]$Admin) {
        if (-not $Admin) { Start-Process $File; return }
        try { return (Start-Process $File $Arguments -Verb RunAs -Wait -PassThru).ExitCode }
        catch { throw (Get-Text 'It was not started with admin rights: {0}' $_.Exception.Message) }
    }

    function Assert-GameClosed {
        if (Get-Process -Name 'Gothic2' -ErrorAction SilentlyContinue) { throw (Get-Text 'Gothic2.exe is running. Close the game and try again. Nothing was changed.') }
    }

    # ---- The game folder, from Steam or GOG ----

    # Returns the full path of the game directory. It has to exist.
    function Resolve-GameDir {
        $dir = if ($GAME_DIR) { $PSCmdlet.GetUnresolvedProviderPathFromPSPath($GAME_DIR) } else { Find-GameDir }
        if (-not (Test-Path -LiteralPath $dir -PathType Container)) { throw (Get-Text 'Game directory not found: {0}' $dir) }
        return (Get-Item -LiteralPath $dir -Force).FullName.TrimEnd('\')
    }

    function Find-GameDir {
        foreach ($dir in $PSScriptRoot, (Get-Location -PSProvider FileSystem).ProviderPath) {
            if (-not $dir) { continue }
            foreach ($marker in $GAME_MARKERS) {
                if (Test-Path -LiteralPath (Join-Path $dir $marker)) { return $dir }
            }
        }
        # A player with the GOG version may not have Steam
        $steam = try { Get-SteamLibrary | Where-Object { Test-Path -LiteralPath "$_\steamapps\appmanifest_$APP_ID.acf" } | Select-Object -First 1 } catch { }
        if ($steam) { $steam = "$steam\steamapps\common\$INSTALL_DIR_NAME" }
        if ($steam -and (Test-Path -LiteralPath $steam)) { return $steam }
        $gog = Get-GogDir
        if ($gog) { return $gog }
        if ($steam) { return $steam }    # for the error message
        if ($MENU) { throw (Get-Text 'Archolos was not found, neither from Steam nor from GOG. Choose the game folder in the menu, under More options.') }
        throw (Get-Text 'Archolos was not found, neither from Steam nor from GOG. Pass -GameDir.')
    }

    function Get-SteamDir {
        if ($STEAM_DIR) { return $STEAM_DIR }
        $key = Get-ItemProperty 'HKCU:\Software\Valve\Steam' -ErrorAction SilentlyContinue
        if (-not $key.SteamPath) { throw (Get-Text 'Steam was not found in the registry. Pass -SteamDir.') }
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

    # Returns the folder of the GOG version, or nothing.
    function Get-GogDir {
        foreach ($node in 'WOW6432Node\', '') {
            $path = (Get-ItemProperty "HKLM:\SOFTWARE\${node}GOG.com\Games\$GOG_ID" -ErrorAction SilentlyContinue).path
            if ($path -and (Test-Path -LiteralPath $path)) { return $path }
        }
    }

    # Returns whether this folder has the GOG version.
    function Test-GogGame([string]$Dir) {
        if (-not $Dir) { return $false }
        return (Test-Path -LiteralPath (Join-Path $Dir "goggame-$GOG_ID.info")) -or
            ((Test-Path -LiteralPath (Join-Path $Dir 'System\KmGog.dll')) -and -not (Test-Path -LiteralPath (Join-Path $Dir 'System\KmSteam.dll')))
    }

    # Returns what GOG's files in the game folder say about the installation: Build, Products, Codes of the
    # languages, and the Language by name. What they do not say is empty.
    function Get-GogInfo([string]$Dir) {
        $products = @(Get-ChildItem -LiteralPath $Dir -Filter 'goggame-*.info' -File | ForEach-Object { if ($_.Name -match '^goggame-(\d{1,20})\.info\z') { $Matches[1] } })
        $info = [PSCustomObject]@{ Build = ''; Products = @(@($GOG_ID) + $products | Sort-Object -Unique); Codes = @(); Language = '' }
        # Some versions of GOG Galaxy have the build in a second file
        foreach ($file in "goggame-$GOG_ID.info", "goggame-$GOG_ID.id") {
            try { $json = [IO.File]::ReadAllText((Join-Path $Dir $file)) | ConvertFrom-Json } catch { continue }
            if (-not $info.Build -and "$($json.buildId)" -match '^\d{1,30}\z') { $info.Build = "$($json.buildId)" }
            if (-not $info.Codes) { $info.Codes = @($json.languages | Where-Object { $_ -match '^[a-z]{2}(-[A-Z]{2})?\z' }) }
        }
        if ($info.Codes) { $info.Language = [string]($GOG_LANGUAGES.Keys | Where-Object { $_ -like "$($info.Codes[0])*" } | Select-Object -First 1 | ForEach-Object { $GOG_LANGUAGES[$_] }) }
        return $info
    }

    # Returns the text of Steam's file about the installed game, or nothing if there is none. The GOG version
    # can be in the folder of a Steam library, and then this file is not about it.
    function Read-SteamAppFile([string]$Dir) {
        if (-not $Dir -or (Test-GogGame $Dir)) { return }
        $steamapps = Split-Path (Split-Path $Dir -Parent) -Parent
        if (-not $steamapps) { return }
        $acf = Join-Path $steamapps "appmanifest_$APP_ID.acf"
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
            $choice.Language = [string]($GAME_LANGUAGES | Where-Object { $_.Depot -in $depots } | Select-Object -First 1).Id
        }
        return $choice
    }

    function Get-BranchName([string]$Branch) {
        if ($Branch -eq 'public') { return Get-Text 'base branch' }
        return Get-Text '"{0}" branch' $Branch
    }

    # Returns the language Steam is set to and whether the installed game has files for it, or nothing
    # if the language is unknown. Works offline.
    function Get-LanguageState {
        $choice = Get-SteamChoice $GAME_DIR
        $lang = $GAME_LANGUAGES | Where-Object { $_.Id -eq $choice.Language }
        if (-not $lang) { return }
        $depot = Get-InstalledDepot $GAME_DIR | Where-Object { $_.Id -eq $lang.Depot -and $_.Size -ne '0' }
        return [PSCustomObject]@{ Name = Get-Text $lang.Name; Branch = Get-BranchName $choice.Branch; HasFiles = [bool]$depot }
    }

    # Returns how to get the original game files back.
    function Get-VerifyText {
        if (Test-GogGame $GAME_DIR) { return Get-Text 'In GOG Galaxy, open the game > button next to Play > Manage installation > Verify / Repair. Without GOG Galaxy, run the installer from GOG again.' }
        return Get-Text 'In Steam, right-click the game > Properties > Installed Files > Verify integrity of game files.'
    }

    # ---- Internet ----

    function Assert-WebSource([string]$Url) {
        foreach ($source in $WEB_SOURCES) {
            if (([Uri]$Url).AbsoluteUri.StartsWith($source, [StringComparison]::OrdinalIgnoreCase)) { return }
        }
        throw (Get-Text 'Refused to download from an unknown address: {0}' $Url)
    }

    # Sends a request and returns the response. With a File, saves the answer there. All requests come through
    # here, so that only $WEB_SOURCES are possible and the log has every address.
    function Invoke-Web([string]$Url, [string]$File) {
        Assert-WebSource $Url
        Add-LogLine "ONLINE     $Url"
        $request = @{ Uri = $Url; UseBasicParsing = $true; TimeoutSec = $WEB_TIMEOUT }
        if ($File) { $request.OutFile = $File; $request.PassThru = $true; $request.TimeoutSec = $DOWNLOAD_TIMEOUT }
        $ProgressPreference = 'SilentlyContinue'    # the progress bar makes downloads very slow
        $protocol = [Net.ServicePointManager]::SecurityProtocol
        try {
            # If Windows does not pick the TLS version by itself (0), only TLS 1.2 is allowed: old settings may
            # leave it out, or allow versions that are no longer safe.
            if ([int]$protocol -ne 0) { [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12 }
            $response = Invoke-WebRequest @request
        }
        catch {
            $reason = $_.Exception.Message
            if ($_.Exception.Status -in 'ConnectFailure', 'NameResolutionFailure', 'Timeout') { $reason = Get-Text '{0}. Check your connection, and whether a firewall blocks PowerShell.' ($reason.TrimEnd('.')) }
            if ($File) { $reason = Get-Text 'Could not download {0}: {1}' $Url $reason }
            throw $reason
        }
        finally { [Net.ServicePointManager]::SecurityProtocol = $protocol }
        # GitHub sends its files from another address. What follows the "?" in it is a key, so it is left out.
        $size = if ($File) { (Get-Item -LiteralPath $File).Length } else { $response.RawContentLength }
        Add-LogLine "RECEIVED   $size bytes from $($response.BaseResponse.ResponseUri.GetLeftPart('Path'))"
        Assert-WebSource $response.BaseResponse.ResponseUri.AbsoluteUri
        return $response
    }

    # Returns the text at this address. It is decoded here, because PowerShell takes UTF-8 for something else
    # if the server does not name it. Some editors put a BOM in front, which is no part of the text.
    function Read-WebText([string]$Url) { return [Text.Encoding]::UTF8.GetString((Invoke-Web $Url).RawContentStream.ToArray()).TrimStart([char]0xFEFF) }

    # Downloads a file to the temporary download folder and returns its path. Checks that it is complete and,
    # if given, its SHA-256.
    function Save-WebFile([string]$Url, [string]$FileName, [string]$Sha256) {
        $path = Join-Path $DOWNLOAD_DIR ([IO.Path]::GetFileName($FileName))
        [void][IO.Directory]::CreateDirectory($DOWNLOAD_DIR)
        $length = (Invoke-Web $Url $path).BaseResponse.ContentLength    # -1 if the server does not say it
        if ($length -ge 0 -and (Get-Item -LiteralPath $path).Length -ne $length) { throw (Get-Text 'The download is incomplete: {0}' $Url) }
        if ($Sha256) { Assert-Hash $path $Sha256 $Url }
        return $path
    }

    # Get-FileHash returns nothing with -WhatIf
    function Get-Hash([string]$Path, [string]$Algorithm = 'SHA256') {
        $hasher = [Security.Cryptography.HashAlgorithm]::Create($Algorithm)
        $stream = [IO.File]::OpenRead($Path)
        try { return [BitConverter]::ToString($hasher.ComputeHash($stream)).Replace('-', '') }
        finally { $stream.Dispose(); $hasher.Dispose() }
    }

    function Assert-Hash([string]$Path, [string]$Expected, [string]$Url, [string]$Algorithm = 'SHA256') {
        if ((Get-Hash $Path $Algorithm) -ne $Expected) { throw (Get-Text 'The download is damaged or was changed (its checksum does not match): {0}' $Url) }
    }

    # ---- Gothic archives ----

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

    # Returns the DLLs in the game's own archives, with the archive each one is in.
    function Get-GameDll {
        $dlls = @{}
        foreach ($file in (Get-ChildItem -LiteralPath (Join-Path $GAME_DIR 'Data') -File | Where-Object { $_.Extension -in '.mod', '.vdf' })) {
            # An unreadable archive only means that there is no warning about it
            try { foreach ($dll in (Read-VdfDll $file.FullName)) { $dlls[$dll.Name] = $file.Name } } catch { continue }
        }
        return $dlls
    }

    # ---- Extras: plugins and the renderer, recorded in a file in the game directory ----

    # Returns the cleaned up relative path of a file of an extra. Refuses all places that are not in
    # $EXTRA_FOLDERS or $EXTRA_ARCHIVES.
    function Resolve-ExtraPath([string]$RelativePath) {
        $full = [IO.Path]::GetFullPath((Join-Path $GAME_DIR $RelativePath))
        if ($full.StartsWith("$GAME_DIR\", [StringComparison]::OrdinalIgnoreCase)) {
            $path = $full.Substring($GAME_DIR.Length + 1)
            if ($path -match $EXTRA_ARCHIVES) { return $path }
            foreach ($folder in $EXTRA_FOLDERS) { if ($path.StartsWith("$folder\", [StringComparison]::OrdinalIgnoreCase)) { return $path } }
        }
        throw "a file is outside $($EXTRA_FOLDERS -join ' and '): $RelativePath"
    }

    # Returns the installed extras: Name, Source, Version, Installed, Files (Path, Sha256, Original).
    # Original is the backup of the file that was replaced, relative to "<game directory>_removed".
    function Get-Extra {
        $path = Join-Path $GAME_DIR $RECORD_FILE
        if (-not (Test-Path -LiteralPath $path)) { return }
        try {
            $extras = @((Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json).extras)
            foreach ($extra in $extras) {
                # The name can be a part of a command that the script shows, so it must not have quotes or spaces
                if ($extra.Name -notmatch '^[\w.-]+\z' -or -not $extra.Files) { throw 'an entry is incomplete' }
                foreach ($file in $extra.Files) {
                    [void](Resolve-ExtraPath $file.Path)
                    if ("$($file.Original)" -split '[\\/]' -contains '..') { throw "a backup is outside the backup folder: $($file.Original)" }
                }
            }
        }
        # Going on without it would make cleanup move the extras out
        catch { throw (Get-Text '{0} is damaged ({1}). It lists the extras this script installed. Delete it to continue without them.' $path $_.Exception.Message) }
        return $extras
    }

    function Save-Extra($Extras) {
        $path = Join-Path $GAME_DIR $RECORD_FILE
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
            $target = Join-Path $GAME_DIR $item.Path
            if (-not (Test-Path -LiteralPath $target)) { return $false }
            if (-not $item.Keep -and (Get-Hash $target) -ne (Get-Hash $item.Source)) { return $false }
        }
        return $true
    }

    # Installs files as one extra. Items have a Path relative to the game directory and a Source file.
    # Items with Keep are settings, which are left alone if the user has changed them.
    # Either all files are installed, or everything is put back as it was. That also goes for the extra with
    # the name in Replaces, which is treated like an older version of this one.
    function Install-Extra([string]$Name, [string]$Source, [string]$Version, $Items, [string]$Replaces) {
        $Items = @($Items)
        if ($Items.Count -eq 0) { throw "$Name has no files to install." }
        foreach ($item in $Items) {
            try { $item.Path = Resolve-ExtraPath $item.Path } catch { throw (Get-Text '{0} was not installed: {1}' $Name $_.Exception.Message) }
        }
        if (@($Items.Path | Sort-Object -Unique).Count -ne $Items.Count) { throw "$Name was not installed: it has two files with the same path." }
        $extras = @(Get-Extra)
        $old = $extras | Where-Object { $_.Name -in $Name, $Replaces }
        $others = @($extras | Where-Object { $_.Name -notin $Name, $Replaces })
        foreach ($other in $others) {
            $shared = @($other.Files | Where-Object { $_.Path -in $Items.Path })
            if ($shared) { throw (Get-Text '{0} and {1} both contain {2}. Uninstall {3} first.' $Name $other.Name ($shared[0].Path) $other.Name) }
        }
        if (-not $PSCmdlet.ShouldProcess($GAME_DIR, "Install $Name ($($Items.Count) files)")) { return }

        $done = @()
        $files = @()
        try {
            foreach ($item in $Items) {
                $target = Join-Path $GAME_DIR $item.Path
                $existed = Test-Path -LiteralPath $target
                $previous = $old.Files | Where-Object { $_.Path -eq $item.Path }
                $original = [string]$previous.Original
                if ($existed -and $item.Keep -and (-not $previous -or (Get-Hash $target) -ne $previous.Sha256)) {
                    if ($previous) { $files += $previous }
                    Write-Log (Get-Text 'Kept your settings in {0}' $item.Path)
                    continue
                }
                if ($existed) {
                    Backup-GameFile $item.Path 'replaced'
                    # On an update, the file is the old version of the extra, so the original stays the same.
                    # Unless Steam has put a game file back since then.
                    if (-not $previous -or ($original -and (Get-Hash $target) -ne $previous.Sha256)) {
                        $original = "$(Split-Path $BACKUP_DIR -Leaf)\replaced\$($item.Path)"
                    }
                }
                $done += [PSCustomObject]@{ Path = $item.Path; Existed = $existed }
                [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                Copy-Item -LiteralPath $item.Source -Destination $target -Force
                $files += [PSCustomObject]@{ Path = $item.Path; Sha256 = Get-Hash $target; Original = $original }
            }
            # Files of the old version that the new one no longer has
            $dropped = @($old.Files | Where-Object { $_ -and $_.Path -notin $Items.Path })
            $new = [PSCustomObject]@{ Name = $Name; Source = $Source; Version = $Version; Installed = (Get-Date -Format 'yyyy-MM-dd HH:mm:ss'); Files = @($files) + $dropped }
            Save-Extra ($others + $new)
        }
        catch {
            $reason = $_.Exception.Message
            $stuck = @(foreach ($file in $done) {
                    $target = Join-Path $GAME_DIR $file.Path
                    try {
                        if ($file.Existed) { Copy-Item -LiteralPath (Join-Path "$BACKUP_DIR\replaced" $file.Path) -Destination $target -Force }
                        else {
                            if (Test-Path -LiteralPath $target) { Remove-Item -LiteralPath $target -Force }
                            Remove-EmptyDir ([IO.Path]::GetDirectoryName($target))
                        }
                    }
                    catch { $file.Path }
                })
            if ($stuck) { throw (Get-Text '{0} was not installed: {1} These files could not be put back, so run the check again: {2}' $Name $reason ($stuck -join ', ')) }
            throw (Get-Text '{0} was not installed, and the game is as it was before: {1}' $Name $reason)
        }
        foreach ($file in $files) { Add-LogLine "INSTALLED  $($file.Path)" }
        if ($dropped) {
            Remove-ExtraFile $dropped | Out-Null
            $new.Files = @($files)
            Save-Extra ($others + $new)
        }
        Write-Log (Get-Text 'Installed {0} ({1} files)' $Name $files.Count) -ForegroundColor Green
    }

    # Moves files of an extra to the backup folder and puts replaced game files back.
    # Returns the files that could not be removed.
    function Remove-ExtraFile($Files) {
        foreach ($file in $Files) {
            $target = Join-Path $GAME_DIR $file.Path
            try {
                if (Test-Path -LiteralPath $target) {
                    # After a game update, the backup would be older than this file
                    if ($file.Original -and (Get-Hash $target) -ne $file.Sha256) {
                        Write-Log (Get-Text 'Kept {0}, because it was replaced after the installation.' $file.Path)
                        continue
                    }
                    Backup-GameFile $file.Path 'uninstalled' -Move
                    Add-LogLine "REMOVED    $($file.Path)"
                }
                if ($file.Original) {
                    $backup = Join-Path "${GAME_DIR}_removed" $file.Original
                    if (Test-Path -LiteralPath $backup) {
                        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($target))
                        Copy-Item -LiteralPath $backup -Destination $target -Force
                        Add-LogLine "RESTORED   $($file.Path)"
                    }
                    else { Write-LogWarning (Get-Text 'The backup of {0} is gone. To get the file back: {1}' $file.Path (Get-VerifyText)) }
                }
                Remove-EmptyDir ([IO.Path]::GetDirectoryName($target))
            }
            catch {
                Write-LogWarning (Get-Text 'Could not remove {0}: {1}' $file.Path $_.Exception.Message)
                $file
            }
        }
    }

    # The name "all" means every extra. "?" shows the list and asks, which is what the menu uses.
    function Uninstall-Extra([string[]]$Names) {
        $extras = @(Get-Extra)
        if ($extras.Count -eq 0) {
            $nothing = Get-Text 'This script has not installed any extras in this game directory.'
            if ($Names -contains '?') { Write-Log $nothing; return }
            throw $nothing
        }
        if ($Names -contains '?') {
            for ($i = 0; $i -lt $extras.Count; $i++) { Write-Host ('{0,3}. {1}' -f ($i + 1), $extras[$i].Name) }
            $answer = "$(Read-Answer (Get-Text 'Numbers or names to remove, separated by commas, or "all". Enter = none'))".Trim()
            $Names = @(if ($answer -eq 'all') { 'all' } else { Resolve-Name $answer $extras.Name })
            if (-not $Names) { Write-Log (Get-Text 'Nothing was removed.'); return }
        }
        if ($Names -contains 'all') { $Names = @($extras | ForEach-Object { $_.Name }) }
        foreach ($name in $Names) {
            if ($name -notin $extras.Name) { throw (Get-Text 'Not installed: {0}. Installed: {1}' $name ($extras.Name -join ', ')) }
        }
        foreach ($name in $Names) {
            $extra = $extras | Where-Object { $_.Name -eq $name }
            if (-not $extra) { continue }    # the name was given twice
            if (-not $PSCmdlet.ShouldProcess($GAME_DIR, "Uninstall $($extra.Name) ($(@($extra.Files).Count) files)")) { continue }
            $left = @(Remove-ExtraFile $extra.Files)
            $extra.Files = $left
            $extras = @($extras | Where-Object { $_.Files })
            Save-Extra $extras
            if ($left) { throw (Get-Text '{0} was only partly uninstalled. Files left: {1}. Close the game and try again.' $extra.Name $left.Count) }
            Write-Log (Get-Text 'Uninstalled {0}' $extra.Name) -ForegroundColor Green
        }
        if ($Names | Where-Object { $_ -in $RENDERERS.Name }) { Show-UselessTool }
    }

    # ---- Plugins and tools ----

    # Returns the plugins to choose from: Name, Url, About, Recommended. The recommended ones come first.
    # There may be a hosted list and one next to the script. The newer one counts: a downloaded one may be old,
    # and one that was just changed may not be hosted yet.
    function Get-CurrentPlugin {
        $data = $null
        $reason = ''
        $local = $null
        $path = if ($PSScriptRoot) { Join-Path $PSScriptRoot $PLUGIN_FILE }
        if ($path -and (Test-Path -LiteralPath $path)) {
            try { $local = Get-Content -LiteralPath $path -Raw -Encoding UTF8 | ConvertFrom-Json } catch { $reason = " $($_.Exception.Message)" }
        }
        if ($BASE_URL) { try { $data = Read-WebText "$BASE_URL/$PLUGIN_FILE" | ConvertFrom-Json } catch { $reason = " $($_.Exception.Message)" } }
        if ($local.plugins -and (-not $data.plugins -or "$($local.updated)" -ge "$($data.updated)")) {
            if ($BASE_URL -and -not $data.plugins) { Write-LogWarning (Get-Text 'Could not get the current list of plugins. Using the one next to this script.{0}' $reason) }
            Add-LogLine "List of plugins: $path"
            $data = $local
        }
        elseif ($data) { Add-LogLine "List of plugins: $BASE_URL/$PLUGIN_FILE" }
        # The name becomes the name of a file or folder, so it can't be ".."
        $list = @($data.plugins | Where-Object { $_.name -match '^\w[\w.-]*\z' -and $_.url } | Sort-Object { $_.recommended -ne $true }, name)
        if (-not $list) { throw (Get-Text 'Could not get the list of plugins ({0}).{1}' $PLUGIN_FILE $reason) }
        Write-Log (Get-Text 'Union plugins on sefaris.eu, as of {0}' $data.updated)
        return $list
    }

    # Turns an answer such as "2, zUtilities" into names from the list.
    function Resolve-Name([string]$Words, [string[]]$List) {
        $found = @(foreach ($word in ($Words -split '[,\s]+' | Where-Object { $_ })) {
                $name = $List | Where-Object { $_ -eq ($word -replace '\.(vdf|dll)$') }
                if (-not $name -and $word -match '^\d{1,3}$' -and [int]$word -ge 1 -and [int]$word -le $List.Count) { $name = $List[[int]$word - 1] }
                if (-not $name) { throw (Get-Text 'Unknown name: {0}. Available: {1}' $word ($List -join ', ')) }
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
                if ($recommended -and $i -eq $recommended.Count) { Write-Host "`n$(Get-Text 'OTHER PLUGINS, not tested with Archolos:')" -ForegroundColor Yellow }
                if ($recommended -and $i -eq 0) { Write-Host "`n$(Get-Text 'RECOMMENDED by HRY, tested with Archolos:')" -ForegroundColor Green }
                $mark = if ($list[$i].Name -in $installed) { "$(Get-Text '[installed]') " }
                Write-Host ('{0,3}. {1,-31}{2}{3}' -f ($i + 1), $list[$i].Name, $mark, (Get-Text $list[$i].About))
            }
            Write-Host ''
            $Names = if ($recommended) { Read-Answer (Get-Text 'Numbers or names to install, separated by commas, or "rec" for all recommended ones. Enter = none') }
            else { Read-Answer (Get-Text 'Numbers or names to install, separated by commas. Enter = none') }
        }
        if ($recommended) { $Names = $Names -replace '(?<![\w.-])rec(ommended)?(?![\w.-])', ($recommended -join ',') }
        $picked = @(Resolve-Name $Names $list.Name)
        Add-LogLine "Plugins picked: $($picked -join ', ')"
        return $list | Where-Object { $_.Name -in $picked }
    }

    # Returns the tools with the given names. Without names, shows the list and asks.
    function Select-Tool([string]$Names) {
        if (-not $Names) {
            $installed = @(Get-Extra | ForEach-Object { $_.Name })
            Write-Log (Get-Text 'Tools that HRY recommends. They are not Union plugins. You can choose the version of DXVK.')
            for ($i = 0; $i -lt $TOOL_LIST.Count; $i++) {
                $mark = if ($TOOL_LIST[$i].Name -in $installed) { "$(Get-Text '[installed]') " }
                Write-Host ('{0,3}. {1,-12}{2}{3}' -f ($i + 1), $TOOL_LIST[$i].Name, $mark, (Get-Text $TOOL_LIST[$i].About))
            }
            Write-Host ''
            $Names = Read-Answer (Get-Text 'Numbers or names to install, separated by commas. Enter = none')
        }
        # "DXVK-2.7.1" is a tool and its version
        $versions = @{}
        $words = foreach ($word in ($Names -split '[,\s]+' | Where-Object { $_ })) {
            $parts = $word.Split('-', 2)
            if ($parts[1]) { $versions[$parts[0]] = $parts[1] }
            $parts[0]
        }
        $picked = @(Resolve-Name ($words -join ',') $TOOL_LIST.Name)
        foreach ($tool in ($TOOL_LIST | Where-Object { $_.Name -in $picked })) {
            $version = $versions[$tool.Name]
            if ($version -and $version -notin $tool.Versions.Version) {
                $known = if ($tool.Versions) { $tool.Versions | ForEach-Object { "$($tool.Name)-$($_.Version)" } } else { $TOOL_LIST.Name }
                throw (Get-Text 'Unknown name: {0}. Available: {1}' "$($tool.Name)-$version" ($known -join ', '))
            }
            if ($tool.NeedsRenderer -and -not (Test-Dx11Renderer)) {
                Write-LogWarning (Get-Text 'There is no DirectX 11 renderer in the game folder, and {0} does nothing without one.' $tool.Name)
                Write-Hint (Get-Text 'To install the renderer first,') 'Renderer'
                if (-not (Read-YesNo (Get-Text 'Install {0} anyway?' $tool.Name))) { continue }
            }
            if ($tool.Versions) {
                if (-not $version) { $version = Select-DxvkVersion }
                if (-not $version) { continue }
                # A copy of the tool with the Archive, or the Tag and Sha256, of this version
                $tool = $tool.PSObject.Copy()
                ($tool.Versions | Where-Object { $_.Version -eq $version }).PSObject.Properties | ForEach-Object { $tool | Add-Member $_.Name $_.Value -Force }
            }
            Add-LogLine "Tool picked: $($tool.Name) $version".TrimEnd()
            $tool
        }
    }

    # Shows the graphics cards of this PC and the versions of DXVK. Returns the version that the player picks,
    # or nothing.
    function Select-DxvkVersion {
        Write-Log ''
        Write-Log (Get-Text 'Graphics cards of this PC, detected as:')
        $cards = @(Get-GraphicsCard)
        foreach ($card in $cards) { Write-Log ('   {0}, {1}' -f $card.Name, $(if ($card.Vulkan) { "Vulkan $($card.Vulkan)" } else { Get-Text 'Vulkan version not found' })) }
        if (-not $cards) { Write-Log (Get-Text '   no graphics card found') }
        Write-Log ''
        Write-Log (Get-Text 'According to HRY, DXVK usually works best with AMD graphics cards. Which version fits depends on the Vulkan version of your graphics driver. If one causes problems, try an older one.')
        $installed = (Get-Extra | Where-Object { $_.Name -eq 'DXVK' }).Version
        for ($i = 0; $i -lt $DXVK_VERSIONS.Count; $i++) {
            $version = $DXVK_VERSIONS[$i].Version
            $mark = if ($installed -match "^v$([regex]::Escape($version))(\.|\z)") { "$(Get-Text '[installed]') " }
            Write-Host ('{0,3}. {1,-13}{2}{3}' -f ($i + 1), "DXVK $version", $mark, (Get-Text $DXVK_VERSIONS[$i].About))
        }
        Write-Host ''
        $number = Read-Choice (Get-Text 'Number, or Enter for nothing') $DXVK_VERSIONS.Count
        if ($number) { return $DXVK_VERSIONS[$number - 1].Version }
    }

    # Returns the graphics cards of this PC: Name, and the Vulkan version of the driver for 32-bit programs. The
    # version is empty if there is none, or if the driver is so old that it is not listed with the card.
    function Get-GraphicsCard {
        foreach ($card in @(Get-CimInstance Win32_VideoController -OperationTimeoutSec 20 -ErrorAction SilentlyContinue)) {
            if ($card.PNPDeviceID -match '^(ROOT|SWD)\\') { continue }    # screens that only a program has made
            try {
                $driver = (Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Enum\$($card.PNPDeviceID)" -ErrorAction Stop).Driver
                $file = @((Get-ItemProperty -LiteralPath "HKLM:\SYSTEM\CurrentControlSet\Control\Class\$driver" -ErrorAction Stop).VulkanDriverNameWoW)[0]
                $vulkan = ([IO.File]::ReadAllText($file) | ConvertFrom-Json).ICD.api_version -replace '^(\d+\.\d+).*', '$1'
            }
            catch { $vulkan = '' }
            [PSCustomObject]@{ Name = $card.Name; Vulkan = $vulkan }
        }
    }

    # Warns about a tool that is still there although its DirectX 11 renderer is not.
    function Show-UselessTool {
        $extras = @(Get-Extra)
        $names = @($TOOL_LIST | Where-Object { $_.NeedsRenderer -and $_.Name -in $extras.Name } | ForEach-Object { $_.Name }) -join ', '
        if (-not $names -or (Test-Dx11Renderer)) { return }
        Write-LogWarning (Get-Text 'There is no DirectX 11 renderer in the game folder, and {0} does nothing without one.' $names)
        Write-Hint (Get-Text 'To remove it too,') "Uninstall $names"
    }

    # Shows the extras that HRY recommends and asks which ones to install. "all" and "settings" skip the question.
    # Returns the picked Plugins and Tools, and whether to install the Renderer and the base Settings.
    function Select-RecommendedExtra([string]$Text) {
        if ($Text -notin '', 'all', 'settings') { throw "Unknown: $Text. Use -RecommendedExtras, or add `"all`" or `"settings`" to skip the question." }
        $number = @{ all = 1; settings = 6 }[$Text]
        $list = @(if ($number -ne 6) { Get-CurrentPlugin | Where-Object { $_.Recommended -eq $true } })
        $included = @($TOOL_LIST | Where-Object { $_.InExtras })
        $separate = @($TOOL_LIST | Where-Object { -not $_.InExtras } | ForEach-Object { $_.Name }) -join ', '
        if ($number -ne 6) {
            if (-not $list) { throw (Get-Text 'The list of plugins has no recommended ones.') }
            $installed = @(Get-Extra | ForEach-Object { $_.Name })
            Write-Log ''
            Write-Log (Get-Text 'HRY''s recommended extras, tested with Archolos. They are not from the game''s authors, and the game runs without them too.')
            foreach ($item in $list + $included + $RENDERERS[0]) {
                Write-Host ('   {0,-22}{1}{2}' -f $item.Name, $(if ($item.Name -in $installed) { "$(Get-Text '[installed]') " }), (Get-Text $item.About))
            }
            Write-Host ('   {0,-22}{1}' -f (Get-Text 'Base settings'), (Get-Text 'A safe starting point in 1920x1080. Replaces your settings, and you can change them in the game'))
        }
        if (-not $number) {
            if ($separate) { Write-Host ''; Write-Hint (Get-Text 'HRY also recommends {0}, mostly for AMD graphics cards. It does not work on every PC, so it is not part of this. To install it,' $separate) 'Tools' }
            Write-Host ''
            Write-Host "  1. $(Get-Text 'Everything: plugins, {0}, renderer and base settings' ($included.Name -join ', '))"
            Write-Host "  2. $(Get-Text 'Everything except the base settings')"
            Write-Host "  3. $(Get-Text 'Only the plugins')"
            Write-Host "  4. $(Get-Text 'Only {0}' ($included.Name -join ', '))"
            Write-Host "  5. $(Get-Text 'Only the renderer')"
            Write-Host "  6. $(Get-Text 'Only the base settings')"
            $number = Read-Choice (Get-Text 'Number, or Enter for nothing') 6
        }
        Add-LogLine "Recommended extras picked: $(('nothing', 'everything', 'everything except the base settings', 'only the plugins', 'only the tools', 'only the renderer', 'only the base settings')[$number])"
        return [PSCustomObject]@{ Plugins = @(if ($number -in 1, 2, 3) { $list }); Tools = @(if ($number -in 1, 2, 4) { $included }); Renderer = $number -in 1, 2, 5; Settings = $number -in 1, 6 }
    }

    # Installs the picked plugins. If one of them fails, it still installs the rest and returns the name of
    # the failed one.
    function Install-Plugin($Picked) {
        $gameDlls = Get-GameDll
        foreach ($plugin in $Picked) {
            try {
                $name = $plugin.Name
                $file = Save-WebFile $plugin.Url "$name.vdf"
                Assert-Vdf $file
                $dlls = @(Read-VdfDll $file | ForEach-Object { $_.Name })
                $installed = Get-Extra | Where-Object { $_.Name -eq $name }
                $item = @{ Path = "Data\Plugins\$name.vdf"; Source = $file }
                if (Test-ExtraCurrent $name $item) {
                    Write-Log (Get-Text '{0} is already installed and up to date' $name)
                    continue
                }
                # Plugins may share helper DLLs with the game, so only a full match counts
                if (-not $installed -and $dlls -and -not ($dlls | Where-Object { -not $gameDlls.ContainsKey($_) })) {
                    Write-LogWarning (Get-Text 'Archolos already includes {0}, in Data\{1}. A second copy can cause problems.' $name ($gameDlls[$dlls[0]]))
                    if (-not (Read-YesNo (Get-Text 'Install {0} anyway?' $name))) { continue }
                }
                Install-Extra -Name $name -Source $plugin.Url -Version '' -Items $item
            }
            catch {
                Write-LogWarning $_.Exception.Message
                $name
            }
        }
    }

    # Installs the picked tools. If one of them fails, it still installs the rest and
    # returns the name of the failed one. After Save-Release, the files are in the folders Data and System.
    function Install-Tool($Picked) {
        foreach ($tool in $Picked) {
            try {
                $release = Save-Release $tool
                $items = @(Get-ChildItem -LiteralPath $release.Folder -Recurse -File -Force | ForEach-Object {
                        $path = $_.FullName.Substring($release.Folder.Length + 1)
                        [PSCustomObject]@{ Path = $path; Source = $_.FullName; Keep = $path -like '*.ini' }
                    })
                # Something like a readme may be next to them, but no part of the tool
                $files = @($items | Where-Object { $_.Path -match '^(Data|System)\\' })
                if (-not $files -or ($tool.Files -and $files.Count -ne $tool.Files.Count) -or ($items | Where-Object { $_ -notin $files -and $_.Path -match '\.(dll|vdf|ini)$' })) {
                    throw (Get-Text 'The latest release of {0} is packed in a way this script does not know, so it was not installed.' $tool.Name)
                }
                Show-RuntimeWarning $tool.Name $files.Source
                if (Test-ExtraCurrent $tool.Name $files) { Write-Log (Get-Text '{0} is already installed and up to date' $tool.Name); continue }
                # Other programs use these names too. ReShade, for example, also comes as a dxgi.dll
                $extras = @(Get-Extra)
                $replaced = @($files | Where-Object { -not $_.Keep -and $_.Path -notin $extras.Files.Path -and (Test-Path -LiteralPath (Join-Path $GAME_DIR $_.Path)) })
                if ($replaced) { Write-LogWarning (Get-Text 'These files were there already and are replaced: {0}. The old ones go to the backup folder and come back if you uninstall {1}.' ($replaced.Path -join ', ') $tool.Name) }
                Install-Extra -Name $tool.Name -Source $release.Page -Version $release.Tag -Items $files
                if ($tool.NeedsRenderer -and -not $WhatIfPreference) { Write-Hint (Get-Text 'To remove {0} again if the game does not start or looks wrong,' $tool.Name) "Uninstall $($tool.Name)" }
            }
            catch {
                Write-LogWarning $_.Exception.Message
                $tool.Name
            }
        }
    }

    # ---- Settings files that can't be changed ----

    # Returns why a settings file can't be changed: ReadOnly, NoAccess or InUse. Nothing if it can. The file has to
    # exist. It is only opened for writing, so its content and its date stay as they are.
    function Get-WriteProblem([string]$RelativePath) {
        $path = Join-Path $GAME_DIR $RelativePath
        try {
            if ((Get-Item -LiteralPath $path -Force).IsReadOnly) { return 'ReadOnly' }
            [IO.File]::Open($path, 'Open', 'Write', 'ReadWrite').Dispose()
        }
        catch [UnauthorizedAccessException] { return 'NoAccess' }
        catch { return 'InUse' }
    }

    # How to get write access, for the player to do. Steam gives it to all users of the PC too.
    function Get-AccessText { return Get-Text 'To allow it: right-click the folder {0} > Properties > Security > Edit > Users > Modify > Allow' $GAME_DIR }

    # Names the files that are read-only. With Ask, offers to turn that off. Some players have set it on purpose, so
    # Enter means no.
    function Unlock-SettingsFile([string[]]$Paths, [switch]$Ask) {
        $locked = @($Paths | Where-Object { (Get-WriteProblem $_) -eq 'ReadOnly' })
        if (-not $locked) { return }
        Write-LogWarning (Get-Text 'Read-only: {0}. If changes such as the resolution do not stay, this is the reason.' ($locked -join ', '))
        if (-not $Ask -or -not (Read-YesNo (Get-Text 'Turn read-only off, so that changes stay? If you did this yourself to protect your settings, press Enter.'))) { return }
        foreach ($path in $locked) {
            try {
                (Get-Item -LiteralPath (Join-Path $GAME_DIR $path) -Force).IsReadOnly = $false
                Write-Log (Get-Text 'Read-only is off now: {0}' $path) -ForegroundColor Green
            }
            catch { Write-LogWarning (Get-Text 'Could not turn read-only off for {0}: {1}' $path $_.Exception.GetBaseException().Message) }
        }
    }

    # For the check: says if the game can't save the player's settings. The file of the renderer only counts if there
    # is one that uses it. A file that is open in another program is no problem by itself, so it is only in the log.
    function Show-SettingsWarning {
        $paths = @($BASE_CONFIGS.Path | Where-Object { (Test-Path -LiteralPath (Join-Path $GAME_DIR $_)) -and ($_ -notlike '*\GD3D11\*' -or (Test-Dx11Renderer)) })
        Unlock-SettingsFile $paths -Ask:$MENU
        $denied = @($paths | Where-Object { (Get-WriteProblem $_) -eq 'NoAccess' })
        if ($denied) {
            Write-LogWarning (Get-Text 'No write access: {0}. If changes such as the resolution do not stay, this is the reason.' ($denied -join ', '))
            Write-Log (Get-AccessText)
        }
        foreach ($path in $paths) {
            $problem = Get-WriteProblem $path
            Add-LogLine "Settings file ${path}: $(if ($problem) { $problem } else { 'can be changed' })"
        }
    }

    # Before the script changes these files: stops if one of them can't be changed, so that it changes none.
    function Assert-SettingsFile([string[]]$Paths) {
        Unlock-SettingsFile $Paths -Ask:(-not $WhatIfPreference)
        foreach ($path in $Paths) {
            switch (Get-WriteProblem $path) {
                'ReadOnly' { throw (Get-Text '{0} is read-only. Turn that off in the properties of the file and try again. Nothing was changed.' $path) }
                'NoAccess' { throw (Get-Text 'No write access: {0}. Your settings stay as they are. {1}' $path (Get-AccessText)) }
                'InUse' { throw (Get-Text '{0} is in use by another program. Close that program and try again. Your settings stay as they are.' $path) }
            }
        }
    }

    # ---- HRY's settings: for plugins, and the base settings ----

    # Returns the settings in one section of an ini file: Name, Value, and the number of the Line. The first
    # one is the header of the section, without a Name.
    function Read-IniSection([string[]]$Lines, [string]$Section) {
        $inside = $false
        for ($i = 0; $i -lt $Lines.Count; $i++) {
            if ($Lines[$i] -match '^\s*\[([^\]]+)\]') {
                $inside = $Matches[1].Trim() -eq $Section
                if ($inside) { [PSCustomObject]@{ Name = ''; Value = ''; Line = $i } }
            }
            elseif ($inside -and $Lines[$i] -match '^\s*([^\s;/\[=][^=]*?)\s*=(.*)') { [PSCustomObject]@{ Name = $Matches[1]; Value = $Matches[2].Trim(); Line = $i } }
        }
    }

    # Downloads HRY's settings for a plugin. Returns the text, which has only the section of this plugin.
    function Get-PluginConfig($Config) {
        $text = [IO.File]::ReadAllText((Save-WebFile "$CONFIG_URL$($Config.File)" $Config.File))
        # An error page, or anything that would change other settings of the game
        if ($text -notmatch "^\[$($Config.Section)\]\s*\n\w+ *=" -or $text -match '[\r\n]\s*\[' -or $text -match '[^\x20-\x7e\r\n\t]') {
            throw (Get-Text 'The settings for {0} on the website are damaged. Nothing was changed.' $Config.Name)
        }
        if ($Config.TurnOn) { $text = $text -replace "(?m)^$($Config.TurnOn)=0", "$($Config.TurnOn)=1" }
        return ($text.TrimEnd() -replace '\r?\n', "`r`n") + "`r`n"
    }

    # Returns the installed plugins that HRY has settings for.
    function Get-ConfigurablePlugin { $PLUGIN_CONFIGS.Name | Where-Object { Test-Path -LiteralPath (Join-Path $GAME_DIR "Data\Plugins\$_.vdf") } }

    # The first copy in a run is the player's file, so a second change must not replace it.
    function Backup-GameIni([string]$Path) {
        if (-not (Test-Path -LiteralPath (Join-Path "$BACKUP_DIR\overwritten" $Path))) { Backup-GameFile $Path 'overwritten' }
    }

    # Puts HRY's settings for the plugins with these names into Gothic.ini, or for none if one of them can't
    # be used. Without names, shows the list and asks. Everything else in the file stays as it is.
    # Offer is for right after an installation: one question for all of them, or none if they are there already.
    # NewFile means that the base settings have just replaced Gothic.ini, so there is nothing left to ask about.
    function Install-PluginConfig([string]$Names, [switch]$Offer, [switch]$NewFile) {
        $path = Join-Path $GAME_DIR 'System\Gothic.ini'
        $encoding = [Text.Encoding]::GetEncoding(1250)    # the one of the game. It keeps every byte
        $text = if (Test-Path -LiteralPath $path) { $encoding.GetString([IO.File]::ReadAllBytes($path)) }
        if ("$text" -notmatch '(?m)^\s*\[GAME\]') { throw (Get-Text 'System\Gothic.ini is missing or damaged. To get it back: {0}' (Get-VerifyText)) }
        Assert-SettingsFile 'System\Gothic.ini'

        if (-not $Offer) {
            $installed = @(Get-ConfigurablePlugin)
            Write-Log (Get-Text 'HRY''s settings for Union plugins. They go into System\Gothic.ini, where you can change them later. Without the plugin, they do nothing.')
            if (-not $Names) {
                for ($i = 0; $i -lt $PLUGIN_CONFIGS.Count; $i++) {
                    Write-Host ('{0,3}. {1,-20}{2}' -f ($i + 1), $PLUGIN_CONFIGS[$i].Name, $(if ($PLUGIN_CONFIGS[$i].Name -in $installed) { Get-Text '[installed]' }))
                }
                $Names = Read-Answer (Get-Text 'Numbers or names, separated by commas, or "all" for all installed ones. Enter = none')
            }
            if ($Names.Trim() -eq 'all') {
                if (-not $installed) { throw (Get-Text 'None of these plugins is installed: {0}' ($PLUGIN_CONFIGS.Name -join ', ')) }
                $Names = $installed -join ','
            }
        }
        $picked = @(Resolve-Name $Names $PLUGIN_CONFIGS.Name)
        Add-LogLine "Settings picked: $($picked -join ', ')"

        # Load and compare all of them before the first question
        $lines = [regex]::Split($text, '(?<=\n)')    # with their line ends, which the game mixes
        $plans = @(foreach ($config in ($PLUGIN_CONFIGS | Where-Object { $_.Name -in $picked })) {
                $new = Get-PluginConfig $config
                $mine = @(Read-IniSection $lines $config.Section)
                $wanted = @(Read-IniSection ($new -split '\n') $config.Section | Where-Object { $_.Name })
                $different = @(foreach ($setting in $mine) {
                        $value = [string]($wanted | Where-Object { $_.Name -eq $setting.Name }).Value
                        # Without a value, HRY uses the default. The version is for the plugin itself
                        if ($value -and $value -cne $setting.Value -and $setting.Name -ne 'Version') { [PSCustomObject]@{ Old = $setting; Value = $value } }
                    })
                [PSCustomObject]@{ Name = $config.Name; Section = $config.Section; New = $new; Mine = $mine; Missing = @($wanted | Where-Object { $_.Name -notin $mine.Name }); Different = $different }
            })

        $ready = @()
        foreach ($plan in $plans) {
            if ($plan.Different) {
                Write-Log (Get-Text '{0}: these settings in your Gothic.ini are different from HRY''s:' $plan.Name)
                foreach ($one in $plan.Different) { Write-Log "   $($one.Old.Name)=$($one.Old.Value)  ->  $($one.Value)" }
                if (-not $Offer -and -not $WhatIfPreference -and -not (Read-YesNo (Get-Text 'Replace your values with HRY''s?'))) {
                    Write-Log (Get-Text 'Kept your settings in {0}' "[$($plan.Section)]")
                    continue
                }
            }
            elseif (-not $plan.Missing) {
                Write-Log (Get-Text '{0}: your Gothic.ini already has HRY''s settings' $plan.Name)
                continue
            }
            $ready += $plan
        }
        # Enter is only a yes if no value of the player is replaced
        if ($Offer -and $ready -and -not $NewFile -and -not (Read-YesNo (Get-Text 'HRY also has settings for these plugins: {0}. Put them into System\Gothic.ini?' ($ready.Name -join ', ')) -DefaultYes:(-not $ready.Different))) { return }
        if (-not $ready) {
            if (-not $Offer) { Write-Log (Get-Text 'Nothing was changed.') }
            return
        }

        foreach ($plan in ($ready | Where-Object { $_.Mine })) {
            foreach ($one in $plan.Different) { $lines[$one.Old.Line] = "$($one.Old.Name)=$($one.Value)`r`n" }
            $header = $plan.Mine[0].Line
            if ($plan.Missing) { $lines[$header] = $lines[$header].TrimEnd() + "`r`n" + -join ($plan.Missing | ForEach-Object { "$($_.Name)=$($_.Value)`r`n" }) }
        }
        $text = -join $lines
        foreach ($plan in ($ready | Where-Object { -not $_.Mine })) { $text = $text.TrimEnd("`r`n") + "`r`n`r`n" + $plan.New }

        $done = $ready.Name -join ', '
        if (-not $PSCmdlet.ShouldProcess($path, "Put in the settings for $done")) { return }
        Backup-GameIni 'System\Gothic.ini'
        [IO.File]::WriteAllBytes($path, $encoding.GetBytes($text))
        Write-Log (Get-Text 'System\Gothic.ini now has HRY''s settings for: {0}' $done) -ForegroundColor Green
    }

    # Downloads one of HRY's base settings files and returns its text.
    function Get-BaseConfig($Config) {
        $text = [Text.Encoding]::UTF8.GetString([IO.File]::ReadAllBytes((Save-WebFile "$CONFIG_URL$($Config.File)" $Config.File)))
        if ($text -notmatch "(?m)^\[$($Config.Section)\]" -or $text -match '[^\x20-\x7e\r\n\t]') {
            throw (Get-Text 'The settings for {0} on the website are damaged. Nothing was changed.' $Config.Path)
        }
        return $text
    }

    # Returns this text with other values. Ini has them as in $VARIANT_FILE: sections with their settings.
    function Edit-BaseConfig([string]$Text, $Ini) {
        $lines = [regex]::Split($Text, '(?<=\n)')
        foreach ($section in $Ini.PSObject.Properties) {
            foreach ($setting in (Read-IniSection $lines $section.Name | Where-Object { $_.Name -and $null -ne $section.Value.($_.Name) })) {
                $lines[$setting.Line] = "$($setting.Name)=$($section.Value.($setting.Name))`r`n"
            }
        }
        return -join $lines
    }

    # Puts HRY's base settings in place of the player's files, after a question. Returns whether they are there now.
    # They exist once for each language of this script. The player picks one, and the language of the game is first.
    # WithRenderer: the renderer's file too, although it may not be installed yet. RendererOnly: only that file,
    # as an offer right after the installation of a renderer. It is the same for all languages.
    function Install-BaseConfig([switch]$WithRenderer, [switch]$RendererOnly) {
        $WithRenderer = $WithRenderer -or $RendererOnly -or (Test-Dx11Renderer)
        $configs = @($BASE_CONFIGS | Where-Object { if ($_.Path -like '*\GD3D11\*') { $WithRenderer } else { -not $RendererOnly } })
        # Load and compare all of them before the first change
        $languages = @($SCRIPT_LANGUAGES[0])
        if (-not $RendererOnly) {
            $json = [IO.File]::ReadAllText((Save-WebFile "$CONFIG_URL$VARIANT_FILE" $VARIANT_FILE))
            $variants = try { $json | ConvertFrom-Json } catch { }    # the next lines say that it is damaged
            $languages = @($SCRIPT_LANGUAGES | Where-Object { $variants.variants.($_.Id) })
            $ofGame = Get-GameLanguage $GAME_DIR
            $first = $languages | Where-Object { $_.Id -eq $(if ($ofGame.Id -in $languages.Id) { $ofGame.Id } else { $variants.default }) }
            if (-not $first) { throw (Get-Text 'The settings for {0} on the website are damaged. Nothing was changed.' $VARIANT_FILE) }
            $languages = @($first) + @($languages | Where-Object { $_.Id -ne $first.Id })
        }
        $texts = @{}
        foreach ($config in $configs) { $texts[$config.Path] = Get-BaseConfig $config }
        $choices = @(foreach ($lang in $languages) {
                $files = @(foreach ($config in $configs) {
                        $path = Join-Path $GAME_DIR $config.Path
                        $exists = Test-Path -LiteralPath $path
                        $key = $config.File -replace '^archolos/'    # $VARIANT_FILE names the files without this folder
                        $text = Edit-BaseConfig $texts[$config.Path] $variants.variants.($lang.Id).ini.$key
                        [PSCustomObject]@{ Path = $config.Path; Text = $text; Exists = $exists; IsThere = $exists -and [IO.File]::ReadAllText($path) -ceq $text }
                    })
                [PSCustomObject]@{ Language = $lang; Files = $files; IsThere = -not ($files | Where-Object { -not $_.IsThere }) }
            })

        $picked = $choices[0]
        if ($WhatIfPreference) { }
        elseif (-not $RendererOnly) {
            Write-Log ''
            Write-Log (Get-Text 'HRY''s base settings replace {0}. The resolution is then 1920x1080.' ($configs.Path -join ', '))
            Write-Log (Get-Text 'All your settings in these files are reset, also keys, volume and plugins. You can change them again in the game. Your old files go to the backup folder.')
            Write-Log (Get-Text 'There is one version for each of these languages. They differ in the settings for the language and the keyboard.')
            for ($i = 0; $i -lt $choices.Count; $i++) {
                $id = $choices[$i].Language.Id
                $note = if ($id -eq $ofGame.Id) { Get-Text 'recommended, because your game is in this language' } elseif ($id -eq $variants.default) { Get-Text 'for all other languages' }
                Write-Host "  $($i + 1). $($choices[$i].Language.OwnName)$(if ($note) { " ($note)" })$(if ($choices[$i].IsThere) { " $(Get-Text '[installed]')" })"
            }
            $number = Read-Choice (Get-Text 'Number of the version to put in now, or Enter to keep your settings') $choices.Count
            Add-LogLine "Base settings picked: $(if ($number) { $choices[$number - 1].Language.Name } else { 'none' })"
            if (-not $number) { Write-Log (Get-Text 'Your settings stay as they are.'); return $false }
            $picked = $choices[$number - 1]
        }
        elseif ($picked.IsThere) { }    # said below, without a question
        elseif ($picked.Files.Exists) {
            if (-not (Read-YesNo (Get-Text 'HRY also has settings for the renderer, with a resolution of 1920x1080. Replace your {0} with them? The old file goes to the backup folder.' $picked.Files.Path))) { return $false }
        }
        elseif (-not (Read-YesNo (Get-Text 'HRY also has settings for the renderer, with a resolution of 1920x1080. You can change them in the game. Put them in now?') -DefaultYes)) { return $false }

        Assert-SettingsFile @($picked.Files | Where-Object { $_.Exists -and -not $_.IsThere } | ForEach-Object { $_.Path })
        foreach ($file in $picked.Files) {
            if ($file.IsThere) { Write-Log (Get-Text '{0} already has HRY''s settings' $file.Path); continue }
            $path = Join-Path $GAME_DIR $file.Path
            if (-not $PSCmdlet.ShouldProcess($path, "Put in HRY's base settings")) { continue }
            if ($file.Exists) { Backup-GameIni $file.Path }
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($path))
            [IO.File]::WriteAllText($path, $file.Text, [Text.Encoding]::ASCII)
            Write-Log (Get-Text '{0} now has HRY''s settings' $file.Path) -ForegroundColor Green
        }
        return $true
    }

    # ---- Renderers ----

    # Returns the renderer that this script has installed, or nothing.
    function Get-InstalledRenderer { Get-Extra | Where-Object { $_.Name -in $RENDERERS.Name } | Select-Object -First 1 }

    # Whether there is a DirectX 11 renderer, also one that was not installed by this script. All of them have
    # this folder. A renderer without DirectX 11 has the same $RENDERER_FILE, but not the folder.
    function Test-Dx11Renderer { (Test-Path -LiteralPath (Join-Path $GAME_DIR $RENDERER_FILE)) -and (Test-Path -LiteralPath (Join-Path $GAME_DIR 'System\GD3D11\Bin')) }

    # Returns the renderer with this name. "GD3D11-" can be left out. No name or "none" means the first one.
    function Resolve-Renderer([string]$Word) {
        $Word = $Word.Trim()
        if (-not $Word -or $Word -eq 'none') { return $RENDERERS[0] }
        $item = $RENDERERS | Where-Object { $_.Name -in $Word, "GD3D11-$Word" }
        if (-not $item) { throw (Get-Text 'Unknown renderer: {0}. Available: {1}' $Word ($RENDERERS.Name -join ', ')) }
        return $item
    }

    # Returns this renderer, or nothing if another one is installed and the player wants to keep it.
    function Confirm-Renderer($Item) {
        $installed = (Get-InstalledRenderer).Name
        if ($installed -and $installed -ne $Item.Name -and
            -not (Read-YesNo (Get-Text '{0} is installed, and only one renderer can be there. Replace it with {1}?' $installed $Item.Name))) { return }
        return $Item
    }

    # Returns the renderer to install, or nothing. Without a name, shows the list and asks.
    function Select-Renderer([string]$Word) {
        if ($RENDERER_PLUGINS) { return Confirm-Renderer $RENDERERS[0] }    # only this one has optional plugins
        if ($Word) { return Resolve-Renderer $Word }
        $installed = (Get-InstalledRenderer).Name
        Write-Log (Get-Text 'DirectX 11 renderers do not work the same on every PC. If one causes problems, try another one. You always get the newest version, also if it is a test version. Only one can be installed, so your choice replaces the one that is there.')
        for ($i = 0; $i -lt $RENDERERS.Count; $i++) {
            if ($i -eq 0) { Write-Host "`n$(Get-Text 'RECOMMENDED by HRY, tested with Archolos:')" -ForegroundColor Green }
            if ($i -eq 1) { Write-Host "`n$(Get-Text 'OTHER RENDERERS, not tested by HRY:')" -ForegroundColor Yellow }
            if ($RENDERERS[$i].NotDx11) { Write-Host "`n$(Get-Text 'IF NO DIRECTX 11 RENDERER WORKS, HRY recommends:')" -ForegroundColor Yellow }
            $mark = if ($RENDERERS[$i].Name -eq $installed) { "$(Get-Text '[installed]') " }
            Write-Host ('{0,3}. {1,-24}{2}{3}' -f ($i + 1), $RENDERERS[$i].Name, $mark, (Get-Text $RENDERERS[$i].About))
        }
        Write-Host ''
        $number = Read-Choice (Get-Text 'Number, or Enter for nothing') $RENDERERS.Count
        if (-not $number) { return }
        Add-LogLine "Renderer picked: $($RENDERERS[$number - 1].Name)"
        return $RENDERERS[$number - 1]
    }

    # Downloads and unpacks the newest release of a renderer or tool, or the one with its Tag. Returns its Tag,
    # Page and Folder.
    function Save-Release($Item) {
        $url = "$GITHUB_API_URL$($Item.Repository)/releases$(if ($Item.Tag) { "/tags/$($Item.Tag)" } else { '?per_page=10' })"
        function Get-ReleaseFile($Release) {
            $Release.assets | Where-Object { if ($Item.Archive) { $_.name -match $Item.Archive } else { $_.name -like '*.zip' -and $_.name -notmatch $SKIPPED_ZIPS } }
        }
        try { $list = Read-WebText $url | ConvertFrom-Json }
        catch { throw (Get-Text 'Could not look up the latest release of {0}: {1}' $Item.Name $_.Exception.Message) }
        # A new release has no files until GitHub has built them
        $release = $list | Where-Object { Get-ReleaseFile $_ } | Sort-Object published_at -Descending | Select-Object -First 1
        $archives = @(Get-ReleaseFile $release)
        if ($archives.Count -ne 1) { throw (Get-Text 'The latest release of {0} has {1} archives. This script expects one.' $Item.Name $archives.Count) }
        $sha256 = $Item.Sha256
        if (-not $sha256) {
            if ($archives[0].digest -notmatch '^sha256:([0-9a-f]{64})$') { throw (Get-Text 'GitHub has no checksum for the latest release of {0}, so it was not downloaded.' $Item.Name) }
            $sha256 = $Matches[1]
        }
        $tag = $release.tag_name -replace '[^\w.-]', '_'
        Write-Log (Get-Text '{0} {1}, released {2}. Downloading {3} MB. Details: {4}' $Item.Name $tag ($release.published_at -replace 'T.*') ([Math]::Ceiling($archives[0].size / 1MB)) $release.html_url)
        $file = Save-WebFile $archives[0].browser_download_url "$($Item.Name).archive" $sha256
        $folder = Join-Path $DOWNLOAD_DIR $Item.Name
        if ($Item.Files) { Expand-TarFile $file "$folder\System" $Item.Files } else { Expand-ZipFile $file $folder }
        return [PSCustomObject]@{ Tag = $tag; Page = $release.html_url; Folder = $folder }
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

    # Takes only the files with these names out of a .tar.gz. In it, every file comes after a header of 512
    # bytes, with the path at 0, the size at 124 as an octal number and the type at 156. The files are filled up
    # to full blocks of 512 bytes. No path from the archive is used for writing.
    function Expand-TarFile([string]$TarPath, [string]$Folder, [string[]]$Names) {
        [void][IO.Directory]::CreateDirectory($Folder)
        $reader = New-Object IO.BinaryReader(New-Object IO.Compression.GZipStream([IO.File]::OpenRead($TarPath), [IO.Compression.CompressionMode]::Decompress))
        try {
            while ($true) {
                $header = $reader.ReadBytes(512)
                if ($header.Length -lt 512 -or $header[0] -eq 0) { return }    # empty blocks are the end
                $text = [Text.Encoding]::GetEncoding(28591).GetString($header)
                $path = $text.Substring(0, 100).Split([char]0)[0]
                $octal = $text.Substring(124, 12).Trim(" `0")
                if ($octal -notmatch '^[0-7]{1,11}\z') { throw 'The archive is damaged.' }
                $size = [int][Convert]::ToInt64($octal, 8)
                $data = $reader.ReadBytes($size)
                if ($data.Length -ne $size) { throw 'The archive is too short.' }
                [void]$reader.ReadBytes((512 - $size % 512) % 512)
                $name = $Names | Where-Object { $path.EndsWith("/$_", [StringComparison]::Ordinal) }
                if ($name -and $header[156] -in 0, 48) { [IO.File]::WriteAllBytes((Join-Path $Folder ([IO.Path]::GetFileName($name))), $data) }
            }
        }
        finally { $reader.Dispose() }
    }

    # Sorts the files of the unpacked zip. System: items for Install-Extra. Optional: the same for each
    # optional plugin, by name. About: the text file that describes these plugins, if there is one.
    # There are two kinds of zip: with the content of System, or with System and folders next to it. Both may
    # have everything in one more folder.
    function Get-RendererContent([string]$Folder, $Item) {
        $files = @(Get-ChildItem -LiteralPath $Folder -Recurse -File -Force | ForEach-Object { $_.FullName.Substring($Folder.Length + 1) })
        function Test-Folder([string]$Path) { [bool]($files | Where-Object { $_.StartsWith($Path, [StringComparison]::OrdinalIgnoreCase) } | Select-Object -First 1) }
        # The folder with the loader, and GD3D11 next to it, is what goes into System
        $system = $files | Where-Object { $_ -match '(^|\\)ddraw\.dll$' } | ForEach-Object { $_.Substring(0, $_.Length - 'ddraw.dll'.Length) } |
            Where-Object { $Item.NotDx11 -or (Test-Folder "${_}GD3D11\") } | Sort-Object Length | Select-Object -First 1
        $root = $system -replace '(?<=^|\\)system\\$'
        if ($null -eq $system -or ($system -eq $root -and ((Test-Folder "${root}Data\") -or (Test-Folder "${root}System\")))) {
            throw (Get-Text 'The latest release of {0} is packed in a way this script does not know. Nothing was changed. To install it by hand, use -Renderer -UnpackTo <folder>.' $Item.Name)
        }

        $content = [PSCustomObject]@{ System = @(); Optional = @{}; About = '' }
        $extra = @()
        foreach ($file in $files) {
            $source = Join-Path $Folder $file
            if ($file.StartsWith($system, [StringComparison]::OrdinalIgnoreCase)) {
                $path = 'System\' + $file.Substring($system.Length)
                $keep = $path -match '^System\\([^\\]+|GD3D11\\UserSettings)\.ini$'
                $content.System += [PSCustomObject]@{ Path = $path; Source = $source; Keep = $keep }
                continue
            }
            if (-not $file.StartsWith($root, [StringComparison]::OrdinalIgnoreCase)) { continue }
            $path = $file.Substring($root.Length)
            # Install-Extra refuses everything in Data that is not the renderer's own
            if ($path -like 'Data\*') { $content.System += [PSCustomObject]@{ Path = $path; Source = $source; Keep = $false } }
            elseif ($path -like 'Optional Plugins\*') {
                if ($path -like '*\README_EN.txt') { $content.About = $source }
                elseif ($path -match '\\Autorun\\([\w.-]+)\.dll$') { $content.Optional[$Matches[1]] = @() }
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

    # Unpacks a renderer without touching the game.
    function Expand-Renderer($Item) {
        $release = Save-Release $Item
        $target = Join-Path $UNPACK_TO "$($Item.Name)-$($release.Tag)"
        if (Test-Path -LiteralPath $target) { throw "$target already exists." }
        if (-not $PSCmdlet.ShouldProcess($target, "Unpack $($Item.Name) $($release.Tag)")) { return }
        [void][IO.Directory]::CreateDirectory($UNPACK_TO)
        Copy-Item -LiteralPath $release.Folder -Destination $target -Recurse
        Write-Log "Unpacked $($Item.Name) $($release.Tag) to $target" -ForegroundColor Green
    }

    # Installs a renderer in place of the one that this script has installed before, and the optional
    # plugins with the given names. Without names, -RendererPlugins shows them and asks. HasList says whether
    # the list of the game's own files is there, and for the installed version.
    function Install-Renderer($Item, [string]$Names, [switch]$HasList) {
        $release = Save-Release $Item
        $content = Get-RendererContent $release.Folder $Item
        $optional = @($content.Optional.Keys | Sort-Object)
        $recorded = @(Get-Extra | ForEach-Object { $_.Name })
        $old = Get-InstalledRenderer | Where-Object { $_.Name -ne $Item.Name }
        if (-not $RECOMMENDED_EXTRAS) { Write-Log (Get-Text $Item.About) }
        Show-RuntimeWarning 'renderer' $content.System.Source

        if (-not $RENDERER_PLUGINS) { $Names = 'none' }
        if (-not $Names) {
            if ($Item.Name -notin $recorded -and -not $old -and -not (Read-YesNo (Get-Text 'Install {0} {1}?' $Item.Name $release.Tag) -DefaultYes)) { Write-Log (Get-Text 'Nothing was installed.'); return }
            if (-not $optional) { Write-Log (Get-Text 'This release has no optional plugins.') }
            else {
                if ($content.About) { Write-Host ''; Write-Host ([IO.File]::ReadAllText($content.About) -replace '[^\x20-\x7e\r\n\t]') }
                Write-Host (Get-Text 'Optional plugins:')
                for ($i = 0; $i -lt $optional.Count; $i++) {
                    Write-Host ('{0,3}. {1}{2}' -f ($i + 1), $optional[$i], $(if ($optional[$i] -in $recorded) { " $(Get-Text '[installed]')" }))
                }
                $Names = Read-Answer (Get-Text 'Numbers or names to add, separated by commas. Enter = none')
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
        # Only with a list, because one of the game's own files is in this folder too
        $expected = @(if ($HasList) { Read-ListFile $LIST_FILE })
        $folder = Join-Path $GAME_DIR 'System\GD3D11'
        $others = @(if ($HasList -and -not $Item.NotDx11 -and $Item.Name -notin $recorded -and (Test-Path -LiteralPath $folder)) {
                $keep = $expected + $content.System.Path + 'System\GD3D11\UserSettings.ini' + @($old.Files.Path)
                Get-ChildItem -LiteralPath $folder -Recurse -File -Force |
                    ForEach-Object { $_.FullName.Substring($GAME_DIR.Length + 1) } | Where-Object { $_ -notin $keep }
            })
        $move = $others -and -not $WhatIfPreference -and
            ($CLEANUP -or (Read-YesNo (Get-Text 'System\GD3D11 has {0} other files, left over from a renderer or a texture pack. Move them to the backup folder?' $others.Count) -DefaultYes))

        foreach ($name in @($Item.Name) + $picked) {
            $items = if ($name -eq $Item.Name) { $content.System } else { $content.Optional[$name] }
            if (Test-ExtraCurrent $name $items) { Write-Log (Get-Text '{0} is already installed and up to date' $name) }
            else { Install-Extra -Name $name -Source $release.Page -Version $release.Tag -Items $items -Replaces $(if ($name -eq $Item.Name) { $old.Name }) }
        }

        if ($move) {
            foreach ($path in $others) {
                Backup-GameFile $path 'replaced' -Move
                Add-LogLine "MOVED      $path"
                Remove-EmptyDir ([IO.Path]::GetDirectoryName((Join-Path $GAME_DIR $path)))
            }
            # Uninstalling must not bring back only a part of the old renderer
            $extras = @(Get-Extra)
            foreach ($file in ($extras | Where-Object { $_.Name -eq $Item.Name }).Files) {
                if ($file.Path -notin $expected) { $file.Original = '' }
            }
            Save-Extra $extras
            Write-Log (Get-Text 'Moved {0} files of the old renderer to the backup folder' $others.Count)
        }
        elseif ($others) { Write-LogWarning (Get-Text 'System\GD3D11 still has {0} other files. If the graphics have problems, these may be the reason.' $others.Count) }

        if ($old -and -not $WhatIfPreference) {
            Write-Log (Get-Text 'Uninstalled {0}' $old.Name) -ForegroundColor Green
            $settings = 'System\GD3D11\UserSettings.ini'
            if ($Item.Name -in $DX11_RENDERERS -and $old.Name -in $DX11_RENDERERS -and (Test-Path -LiteralPath (Join-Path $GAME_DIR $settings))) { Write-Log (Get-Text 'Your settings from the other renderer are still in {0}. If the graphics look wrong, delete that file.' $settings) }
            $left = @(Get-Extra | Where-Object { $_.Source -eq $old.Source } | ForEach-Object { $_.Name }) -join ', '
            if ($left) { Write-Hint (Get-Text 'Optional plugins that came with {0} are still installed: {1}. To remove them,' $old.Name $left) "Uninstall $left" }
        }
        if ($Item.NotDx11 -and -not $WhatIfPreference) {
            Write-Log (Get-Text 'When you start the game, a window opens where you choose how it runs. HRY recommends DirectX12 there. Set the resolution in System\Gothic.ini, because the screen can stay black if you change it in the game.')
            Show-UselessTool
        }
        $rest = @($optional | Where-Object { $_ -notin $picked })
        if ($rest -and -not $RENDERER_PLUGINS -and -not $RECOMMENDED_EXTRAS) { Write-Hint (Get-Text 'Optional plugins were left out: {0}. To choose from them,' ($rest -join ', ')) 'RendererPlugins' }
    }

    # ---- Visual C++ runtime ----

    # Returns the installed version of the Visual C++ runtime for 32-bit programs, or nothing.
    function Get-VcRuntime {
        foreach ($node in 'WOW6432Node\', '') {
            $key = Get-ItemProperty "HKLM:\SOFTWARE\${node}Microsoft\VisualStudio\14.0\VC\Runtimes\X86" -ErrorAction SilentlyContinue
            if ($key.Version) { return [version]$key.Version.TrimStart('v') }
        }
    }

    # Returns the version of the runtime that these DLLs need, or nothing if they do not use it.
    # Microsoft requires a runtime that is at least as new as the tools a DLL was built with. Their
    # version is in the DLL's header, 26 bytes after its "PE" mark.
    function Get-NeededRuntime([string[]]$Paths) {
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
        if ($uses) { return $needed }
    }

    # Returns the DLLs in System. The renderer and other extras may be among them.
    function Get-SystemDll {
        $system = Join-Path $GAME_DIR 'System'
        if (Test-Path -LiteralPath $system) { (Get-ChildItem -LiteralPath $system -Filter '*.dll' -File).FullName }
    }

    # Warns if these DLLs need a newer runtime than the installed one. What is "game", "renderer" or a name.
    # The game, the renderer and a tool often need the same one, so it warns only once in a run.
    function Show-RuntimeWarning([string]$What, [string[]]$Paths) {
        $needed = Get-NeededRuntime $Paths
        if (-not $needed -or $needed -le $WARNED.Runtime) { return }
        $name = switch ($What) { 'game' { Get-Text 'the game' } 'renderer' { Get-Text 'the renderer' } default { $What } }
        $installed = Get-VcRuntime
        if (-not $installed) {
            Write-LogWarning (Get-Text 'The Microsoft Visual C++ runtime (x86) is missing, but {0} needs it.' $name)
        }
        elseif ([version]"$($installed.Major).$($installed.Minor)" -lt $needed) {
            Write-LogWarning (Get-Text 'The Microsoft Visual C++ runtime (x86) is version {0}.{1}, but {2} was built with {3}. The game may not start.' $installed.Major $installed.Minor $name $needed)
        }
        else { return }
        $WARNED.Runtime = $needed
        Write-Hint (Get-Text 'To install the current one (step 5),') 'Steps'
    }

    function Install-VcRuntime {
        Write-Log (Get-Text '   Downloading {0}' $RUNTIME_FILE)
        $url = $RUNTIME_URL.Replace('/tag/', '/download/') + "/$RUNTIME_FILE"
        $file = Save-WebFile $url $RUNTIME_FILE
        # Open from before the check until the installer has ended, so that no other program can replace the
        # file in between and get admin rights
        $lock = [IO.File]::Open($file, 'Open', 'Read', 'Read')
        try {
            Assert-Hash $file $RUNTIME_SHA256 $url
            Write-Log (Get-Text '   Installing. This can take a few minutes.')
            $code = Start-Program $file '/y' -Admin    # shows its progress and asks nothing
        }
        finally { $lock.Dispose() }
        # The package does not document its exit codes, so look at the result instead
        Add-LogLine "$RUNTIME_FILE ended with code $code"
        if (-not (Get-VcRuntime)) { throw (Get-Text 'The runtime (x86) is still not installed.') }
    }

    # ---- The authors' troubleshooting steps ----

    # Goes through the authors' six steps. Some of them end it early, if the game works by then.
    function Show-Step {
        # Asks, then does it. Returns whether it was done. A failure does not stop the other steps.
        function Invoke-Offer([string]$Question, [scriptblock]$Action) {
            if (-not (Read-YesNo "   $Question")) { return $false }
            try { & $Action | Out-Null; return $true }
            catch { Write-Bad $_.Exception.Message; return $false }
        }
        # Returns whether the game works already, so that nothing is changed without a need
        function Confirm-GameWorks {
            Write-Log ''
            Write-Log (Get-Text 'Now try the game, before you go on here.') -ForegroundColor Cyan
            Write-Log (Get-Text '   The next steps change the whole PC, not only the game. If the game works, you do not need them.')
            if (-not (Read-YesNo (Get-Text '   Does the game work now?'))) { return $false }
            Write-Log (Get-Text '   Good. Then the script stops here and changes nothing else. If there is a problem later, start these steps again.') -ForegroundColor Green
            return $true
        }
        $verifyText = Get-VerifyText
        $gog = Test-GogGame $GAME_DIR
        # Another game in the same Steam library must not be taken for Archolos here
        $installed = $gog -or ([bool](Read-SteamAppFile $GAME_DIR) -and (Split-Path $GAME_DIR -Leaf) -eq $INSTALL_DIR_NAME)

        Write-Log (Get-Text 'Recommended setup from the game''s authors, step by step. They ask you to do all of it.')
        Write-Log (Get-Text 'You decide about each step. Nothing changes without your yes, and Enter skips a step.')

        Write-Log ''
        Write-Log (Get-Text '1. Reinstall the game completely, so that no old files are left.')
        Write-Log ''
        Write-Log (Get-Text '   RECOMMENDED by the authors: a full reinstall. You do this yourself:') -ForegroundColor Cyan
        if ($GAME_DIR) {
            $saves = @(Get-ChildItem -LiteralPath $GAME_DIR -Directory -Filter 'saves*')
            foreach ($folder in $saves) { Write-Log (Get-Text '   - Copy your saves to another place: {0}' $folder.FullName) }
            if (-not $saves) { Write-Log (Get-Text '   - There are no saves in the game folder that you need to copy.') }
        }
        else { Write-Log (Get-Text '   - Copy your saves to another place. They are in the game folder, in a folder that starts with "saves".') }
        if ($gog) { Write-Log (Get-Text '   - In GOG Galaxy, open the game > button next to Play > Manage installation > Uninstall. Without GOG Galaxy, uninstall the game in the settings of Windows.') }
        else { Write-Log (Get-Text '   - In Steam, right-click the game > Manage > Uninstall.') }
        if ($GAME_DIR) { Write-Log (Get-Text '   - Delete the game folder if it is still there: {0}' $GAME_DIR) }
        else { Write-Log (Get-Text '   - Delete the game folder if it is still there.') }
        Write-Log (Get-Text '   - Do steps 3 and 4 below before you install the game again, so that Windows leaves the new files alone.')
        Write-Log (Get-Text '   - Install the game again, and copy your saves back.')

        Write-Log ''
        Write-Log (Get-Text '   ALTERNATIVE without downloading the whole game again:') -ForegroundColor Cyan
        $hadQuestion = $false
        if ($installed) {
            Write-Log (Get-Text '   This script moves files that do not belong to the game to a backup folder, and Steam or GOG Galaxy verifies the rest after step 3. Your saves stay where they are.')
            Write-Log ''
            try {
                Confirm-FileList
                [void](Test-GameFile)
                if ($FILE_COUNT.Unexpected -gt 0) {
                    $hadQuestion = $true
                    Show-MoveInfo '   '
                    # The same as -Cleanup, with the same safety checks
                    [void](Invoke-Offer (Get-Text 'Move all of these to a backup folder next to the game?') {
                            Assert-GameClosed
                            Confirm-FileList
                            try { [void](Test-GameFile -Move) }
                            finally { if (Test-Path -LiteralPath $BACKUP_DIR) { Write-Log (Get-Text '   Backup: {0}' $BACKUP_DIR) } }
                        })
                }
                elseif (-not (Get-NewestListVersion)) { Write-Log (Get-Text '   There is nothing to move now.') }
                if (Get-Extra) { Write-Hint (Get-Text '   What this script installed stays. To remove it too,') 'Uninstall all' }
            }
            catch { Write-Bad $_.Exception.Message }
        }
        else { Write-Log (Get-Text '   Not possible here, because neither Steam nor GOG has installed the game in this folder.') }
        # Without a stop, this step would scroll away before the first question
        if (-not $hadQuestion) { [void](Read-Answer (Get-Text '   Press Enter to go on with step 2')) }

        Write-Log ''
        Write-Log (Get-Text '2. Do not add Union yourself. Version 2.0 of the game already includes it.')
        if ($GAME_DIR) {
            $union = Compare-SteamFile $UNION_FILES
            if (-not $union.Known) { Write-Log (Get-Text '   Could not check this, because there is no data about the original files on this PC.') }
            elseif ($union.Changed) {
                Write-Bad (Get-Text 'These files are missing or not the ones from Steam: {0}' ($union.Changed -join ', '))
                Write-Log "   $verifyText"
            }
            else { Write-Good (Get-Text 'The game''s own Union is in place.') }
        }

        Show-DefenderStep $installed

        # After the exclusions, so that they are there before Steam brings files back
        if ($installed) {
            Write-Log ''
            Write-Log (Get-Text 'Last part of the alternative in step 1: {0} can compare all game files now and download only the ones that are missing or changed. You do not need this after a full reinstall. It may reset your settings in Gothic.ini.' $(if ($gog) { 'GOG Galaxy' } else { 'Steam' }))
            if ($gog) { Write-Log "   $verifyText" }
            elseif (Invoke-Offer (Get-Text 'Let Steam verify the game files now?') { Start-Program "steam://validate/$APP_ID" }) {
                Write-Log (Get-Text '   Steam is checking the files. Wait until it is done.')
                if (-not (Test-SystemZip $GAME_DIR)) { Write-Log (Get-Text '   The next time you check the game files, the script offers to save the System folder, so that you can restore it later.') }
            }
        }
        if ($GAME_DIR -and (Test-Path -LiteralPath $GAME_DIR) -and (Confirm-GameWorks)) { return }

        Write-Log ''
        Write-Log (Get-Text '4. Turn off Smart App Control in Windows Security, so that it does not block the game.')
        $control = Get-SmartAppControl
        if (-not $control) { Write-Good (Get-Text 'Smart App Control was not found on this PC.') }
        elseif ($control -eq 'Off') { Write-Good (Get-Text 'Smart App Control is off.') }
        else {
            if ($control -eq 'On') { Write-Bad (Get-Text 'Smart App Control is on.') }
            else { Write-Bad (Get-Text 'Smart App Control is in evaluation mode. It does not block anything yet, but Windows may turn it on by itself.') }
            Write-Log (Get-Text '   This script does not change it, because it protects the whole PC and has no exceptions for single programs. On some versions of Windows, you can only turn it on again by resetting Windows.') -ForegroundColor Yellow
            Write-Log (Get-Text '   To turn it off: Windows Security > App & browser control > Smart App Control settings > Off')
            if ((Invoke-Offer (Get-Text 'Open this page in Windows Security now?') { Start-Program 'windowsdefender://smartapp/' }) -and $GAME_DIR -and (Confirm-GameWorks)) { return }
        }

        Write-Log ''
        Write-Log (Get-Text '5. Reinstall the Microsoft Visual C++ Redistributable All-in-One, so that all libraries are up to date.')
        $runtime = Get-VcRuntime
        $needed = if ($GAME_DIR) { Get-NeededRuntime (Get-SystemDll) }
        if (-not $runtime) { Write-Bad (Get-Text 'The current runtime (x86) is not installed.') }
        elseif (-not $needed) { Write-Log (Get-Text '   Installed now: version {0} (x86)' $runtime) }
        elseif ([version]"$($runtime.Major).$($runtime.Minor)" -ge $needed) { Write-Good (Get-Text 'Installed now: version {0} (x86). The game does not need a newer one.' $runtime) }
        else { Write-Bad (Get-Text 'Installed now: version {0} (x86), but the game was built with {1}. It may not start.' $runtime $needed) }
        Write-Log (Get-Text '   To do it yourself: {0} from {1}' $RUNTIME_FILE $RUNTIME_URL)
        if ('AMD64' -in $env:PROCESSOR_ARCHITECTURE, $env:PROCESSOR_ARCHITEW6432) {
            Write-Log (Get-Text '   The package (33 MB) is made by abbodi1406, not by Microsoft. It replaces the installed versions with the current ones, for all programs on this PC.')
            if (Invoke-Offer (Get-Text 'Download and install it now? Windows will ask for permission.') { Install-VcRuntime }) { Write-Good (Get-Text 'The installer has finished. Installed now: version {0} (x86)' (Get-VcRuntime)) }
        }

        Write-Log ''
        Write-Log (Get-Text '6. Make sure that the game supports your language.')
        if ($gog) { Show-GogLanguage; Show-DepWarning -InSteps; return }
        $state = Get-LanguageState
        if ($state.HasFiles) { Write-Good (Get-Text 'Steam is set to {0}, and the game has files for it.' $state.Name) }
        elseif ($state) { Write-Bad (Get-Text 'Steam is set to {0}, but the {1} has no files for it.' $state.Name $state.Branch) }
        Write-Hint (Get-Text '   For the languages on each Steam branch, and how to switch,') 'Language'
        if (-not $installed) { Write-Log (Get-Text '   For the GOG version, see the news channel on the authors'' server.') }
        Show-DepWarning -InSteps
    }

    # Step 3. The user picks what to exclude: the folder, only the program files, or nothing. Installed says
    # whether the folder is the one that Steam or GOG has installed the game to.
    function Show-DefenderStep([bool]$Installed) {
        $byHand = Get-Text 'Windows Security > Virus & threat protection > Manage settings > Add or remove exclusions'
        Write-Log ''
        Write-Log (Get-Text '3. Add the game to the exclusions of Windows Defender, so that it is not blocked or scanned.')
        Write-Log (Get-Text '   The authors ask for KmLib.dll, Gothic2.exe and the whole game folder.')
        $active = Show-DefenderStatus
        $folder = if ($GAME_DIR) { $GAME_DIR } else { Get-FutureGameDir }
        if (-not $folder) {
            Write-Log (Get-Text '   Skipped, because the game folder is not known. To add it yourself: {0}' $byHand)
            return
        }
        # An exclusion lowers the protection. So a wrong -GameDir, such as a whole drive, must not get one. The
        # future folder can be there already, with nothing but the saves in it.
        if ($GAME_DIR -and -not $Installed -and -not ($GAME_MARKERS | Where-Object { Test-Path -LiteralPath (Join-Path $folder $_) })) {
            Write-Log (Get-Text '   Skipped, because Archolos was not found in this folder: {0}. To add an exclusion yourself: {1}' $folder $byHand)
            return
        }

        $files = @(Get-ExclusionFile $folder)
        foreach ($file in $files) { Add-LogLine ('   {0,-51}{1}' -f $file.Path, $file.State) }
        $seen = Get-SeenExclusion
        $seenFiles = @($files | Where-Object { $seen[(Join-Path $folder $_.Path)] })
        $last = if ($seen[$folder]) { Get-Text 'the game folder ({0})' $seen[$folder] }
        elseif ($seenFiles.Count -gt 2) { Get-Text '{0} program files of the game' $seenFiles.Count }
        elseif ($seenFiles) { ($seenFiles | ForEach-Object { "$([IO.Path]::GetFileName($_.Path)) ($($seen[(Join-Path $folder $_.Path)]))" }) -join ', ' }
        # If it has not looked yet, there is nothing to say: Windows shows the list only with admin rights
        if ($last) { Write-Log (Get-Text '   Excluded when this script last looked: {0}' $last) }

        # The player may have uninstalled the game after step 1
        if ($GAME_DIR -and (Test-Path -LiteralPath $GAME_DIR)) {
            $verifyText = Get-VerifyText
            $gone = @($files | Where-Object { $_.State -eq 'missing' } | ForEach-Object { $_.Path })
            if ($gone) {
                Write-Bad (Get-Text 'Missing: {0}. Windows Defender may have removed it. Add the exclusion first, then get the original back.' ($gone -join ', '))
                Write-Log "   $verifyText"
            }
            $changed = @($files | Where-Object { $_.State -eq 'changed' } | ForEach-Object { $_.Path })
            if ($changed) {
                Write-Bad (Get-Text 'Not the original: {0}. Get the original back before you exclude it. Choice 2 leaves it out.' ($changed -join ', '))
                if ($seen[$folder] -or ($seenFiles.Path | Where-Object { $_ -in $changed })) { Write-Log (Get-Text '   It was excluded before. Remove that exclusion until you have the original, so that Windows Defender can check the file.') }
            }
            if ($changed -like 'System\*') { Write-Log "   $verifyText" }
            if ($changed -like 'Data\*') { Write-Log (Get-Text '   Delete the file in Data\$Templates$. The game unpacks it again when it starts.') }
        }

        if (-not $active) { return }
        Write-Log ''
        Write-Log (Get-Text '   1. The whole game folder, as the authors ask: {0}' $folder)
        Write-Log (Get-Text '      Windows Defender then checks and blocks nothing in it, also not other Union plugins and renderers you add.')
        Write-Log (Get-Text '   2. Only the program files of the game: Gothic2.exe, KmLib.dll and the plugins that come with it.')
        Write-Log (Get-Text '      Windows Defender still checks everything else, also other Union plugins and renderers you add.')
        Write-Log (Get-Text '   To undo this, or to do it yourself: {0}' $byHand)
        if (-not (Get-Command Add-MpPreference -ErrorAction SilentlyContinue)) { return }
        $number = Read-Choice (Get-Text '   What do you want to exclude, 1 or 2? Windows will ask for permission. Enter = nothing') 2
        Add-LogLine "   What do you want to exclude, 1 or 2? $(if ($number) { $number } else { 'nothing' })"
        if (-not $number) { return }
        $paths = @(if ($number -eq 1) { $folder } else { $files | Where-Object { $_.State -ne 'changed' } | ForEach-Object { Join-Path $folder $_.Path } })
        try { Add-DefenderExclusion $paths } catch { Write-Bad $_.Exception.Message }
    }

    # Says whether Windows Defender is on. This can be read without admin rights. Returns whether an exclusion
    # makes sense: not if another antivirus has taken over.
    function Show-DefenderStatus {
        try {
            $status = Get-MpComputerStatus -ErrorAction Stop
            if ($status.AMRunningMode -and $status.AMRunningMode -ne 'Normal') {
                Write-Log (Get-Text '   Windows Defender: not active (mode: {0}), so an exclusion there would do nothing. If you use another antivirus, add the game folder to its exclusions.' $status.AMRunningMode)
                return $false
            }
            if ($status.AMRunningMode -eq 'Normal' -and $status.RealTimeProtectionEnabled) { Write-Log (Get-Text '   Windows Defender: on') }
            else { Write-Log (Get-Text '   Windows Defender: its real-time protection is off now (mode: {0}). If you use another antivirus, add the exclusions there.' $status.AMRunningMode) }
        }
        catch { Write-Log (Get-Text '   Windows Defender: could not be read. It may be turned off. If you use another antivirus, add the exclusions there.') }
        return $true
    }

    # Returns the folder that Steam will install the game to, or nothing. With several libraries, asks.
    function Get-FutureGameDir {
        $libraries = @(try { Get-SteamLibrary } catch { })    # without Steam, the step is skipped
        $libraries = @($libraries | Where-Object { Test-Path -LiteralPath "$_\steamapps" })
        if (-not $libraries) { return }
        $number = 1
        if ($libraries.Count -gt 1) {
            Write-Log (Get-Text '   The game folder was not found. These are your Steam libraries:')
            for ($i = 0; $i -lt $libraries.Count; $i++) { Write-Log "   $($i + 1). $($libraries[$i])" }
            $number = Read-Choice (Get-Text '   Number of the one you will install the game to. Enter = skip this step') $libraries.Count
            if (-not $number) { return }
        }
        return "$($libraries[$number - 1])\steamapps\common\$INSTALL_DIR_NAME"
    }

    # Returns the game's program files that can be excluded in Windows Defender: Path and State. The folder can
    # also be the one that the game will be installed to.
    function Get-ExclusionFile([string]$Folder) {
        $inSystem = @($EXCLUDED_PLUGINS | ForEach-Object { "System\$_" })
        $steam = Compare-SteamFile ($EXCLUDED_FILES + $inSystem)
        $archives = try { Get-GameDll } catch { @{} }
        $paths = $EXCLUDED_FILES + @($inSystem | Where-Object { $_ -in $steam.Known }) + @($EXCLUDED_PLUGINS | ForEach-Object { 'Data\$Templates$\' + $_ })
        foreach ($path in $paths) {
            $full = Join-Path $Folder $path
            $archive = if ($path -like 'Data\*') { $archives[[IO.Path]::GetFileName($path)] }
            $state = if (-not (Test-Path -LiteralPath $full)) { if ($path -like 'Data\*') { 'not there yet' } else { 'missing' } }
            elseif ($path -in $steam.Changed) { 'changed' }
            elseif ($path -in $steam.Known) { 'original' }
            elseif ($archive) { try { Compare-ArchiveDll $full (Join-Path $Folder "Data\$archive") } catch { 'not checked' } }
            else { 'not checked' }
            [PSCustomObject]@{ Path = $path; State = $state }
        }
    }

    # Returns the exclusions this script has seen in Windows Defender: the full path, and when. They come
    # from the log, because Windows shows the list of exclusions only with admin rights.
    function Get-SeenExclusion {
        $seen = @{}
        try {
            foreach ($match in (Select-String -LiteralPath $LOG_FILE -Pattern $EXCLUDED_TEXT -SimpleMatch -Encoding UTF8 -ErrorAction Stop)) {
                $seen[$match.Line.Substring($match.Line.IndexOf($EXCLUDED_TEXT) + $EXCLUDED_TEXT.Length)] = $match.Line.Substring(0, 19)
            }
        }
        catch { $seen = @{} }    # there may be no log
        return $seen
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
        if ($code -lt 10) { throw (Get-Text 'Windows Defender did not accept it (code {0}). It may be turned off, or managed by another program.' $code) }
        foreach ($path in $Paths) { Add-LogLine "   $EXCLUDED_TEXT$path" }    # for Get-SeenExclusion
        $what = if ($Paths.Count -eq 1) { $Paths[0] } else { Get-Text 'all {0} files' $Paths.Count }
        Write-Log (Get-Text '   OK: Windows Defender excludes {0}. Added now: {1}' $what ($code - 10)) -ForegroundColor Green
    }

    # Returns On, Evaluation or Off, or nothing if this Windows does not have it. Microsoft documents these
    # values for testing. This script never changes them.
    function Get-SmartAppControl {
        $state = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\CI\Policy' -ErrorAction SilentlyContinue).VerifiedAndReputablePolicyState
        if ($null -ne $state) { return @{ 0 = 'Off'; 1 = 'On'; 2 = 'Evaluation' }[[int]$state] }
    }

    # ---- DEP and High DPI ----

    # Returns the words that Windows has for a program in its compatibility settings. Hive is CurrentUser or
    # LocalMachine. It leaves out the part for 32-bit programs, because Windows itself may not look there.
    function Get-CompatWord([string]$Exe, [string]$Hive) {
        $key = [Microsoft.Win32.RegistryKey]::OpenBaseKey($Hive, 'Registry64').OpenSubKey($COMPAT_KEY)
        if (-not $key) { return }
        "$($key.GetValue($Exe))" -split '\s+' | Where-Object { $_ }
        $key.Dispose()
    }

    # Adds words to the compatibility settings of this Windows user, or takes them out. All others stay.
    function Set-CompatWord([string]$Exe, [string[]]$Add, [string[]]$Remove) {
        $old = @(Get-CompatWord $Exe 'CurrentUser')
        $words = @(if ($old) { $old | Where-Object { $_ -notin $Remove } } else { '~' }) + @($Add | Where-Object { $_ })    # Windows starts with ~ too
        if (-not $PSCmdlet.ShouldProcess($Exe, "Set the compatibility settings to `"$words`"")) { return }
        $key = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey($COMPAT_KEY)
        if ($words | Where-Object { $_ -ne '~' }) { $key.SetValue($Exe, "$words") } else { $key.DeleteValue($Exe, $false) }
        $key.Dispose()
        Add-LogLine "Compatibility settings of $Exe, before: `"$old`", now: `"$(Get-CompatWord $Exe 'CurrentUser')`""
        Write-Log (Get-Text '   Done. It counts from the next start of the game.') -ForegroundColor Green
    }

    # Returns whether Windows runs a program with DEP: Off, or if not, what can turn it off: Setting (the
    # compatibility settings), Protection (only the exploit protection of Windows, because the program asks for DEP),
    # or Nothing. By default (OptIn), only programs that ask for DEP have it, and a test on Windows 11 has shown
    # that the compatibility settings do not change that. They count for OptOut. This runs in every check, so it
    # has to be fast: Get-CimInstance knows the policy too, but takes 0.1 s.
    function Get-DepState([string]$Exe) {
        $startOptions = [Microsoft.Win32.Registry]::GetValue('HKEY_LOCAL_MACHINE\SYSTEM\CurrentControlSet\Control', 'SystemStartOptions', '')
        $policy = if ($startOptions -match 'NOEXECUTE=(\w+)') { $Matches[1] } else { 'OptIn' }
        if ($policy -eq 'AlwaysOff') { return 'Off' }
        if ($policy -eq 'AlwaysOn') { return 'Nothing' }
        $bytes = New-Object byte[] 4096    # the start of the program is enough
        try {
            $stream = [IO.File]::OpenRead($Exe)
            try { [void]$stream.Read($bytes, 0, $bytes.Length) } finally { $stream.Dispose() }
        }
        catch { Write-ReadWarning $Exe $_ }    # an antivirus can block it
        $header = [BitConverter]::ToInt32($bytes, 60)
        $asks = $header -ge 0 -and $header + 96 -le $bytes.Length -and ([BitConverter]::ToUInt16($bytes, $header + 94) -band 0x100)
        if (-not $asks -and ($policy -ne 'OptOut' -or $COMPAT_NO_DEP -in @(Get-CompatWord $Exe 'CurrentUser') + @(Get-CompatWord $Exe 'LocalMachine'))) { return 'Off' }
        $set = try { (Get-ProcessMitigation -Name ([IO.Path]::GetFileName($Exe)) -ErrorAction Stop).Dep.Enable } catch { }    # not in every Windows
        if ("$set" -eq 'OFF') { return 'Off' }
        return $(if ($asks) { 'Protection' } else { 'Setting' })
    }

    # Points to the menu item about DEP, if the game runs with it. If only the program asks for it, that is the same
    # on every PC and the game works on most of them, so this is only shown in the steps.
    function Show-DepWarning([switch]$InSteps) {
        $exe = "$GAME_DIR\System\Gothic2.exe"
        if (-not $GAME_DIR -or -not (Test-Path -LiteralPath $exe)) { return }
        $state = Get-DepState $exe
        if ($state -eq 'Off' -or ($state -eq 'Protection' -and -not $InSteps)) { return }
        if ($InSteps) { Write-Log ''; Write-Log (Get-Text 'One more thing to try, which is not from the game''s authors:') }
        Write-Hint (Get-Text 'Windows runs the game with DEP, a memory protection. If the game stops with "Access Violation",') 'Compatibility'
    }

    # Returns how much Windows enlarges everything on the main screen, in percent, or nothing if that is unknown.
    # Windows tells PowerShell 5.1 the size of an enlarged screen (8) and the real one (118). The value in the
    # registry (AppliedDPI) is not used, because it is old after a change until the next sign-in.
    function Get-DisplayScale {
        try {
            $api = Add-Type -Namespace Archolos -Name Screen -PassThru -MemberDefinition @"
                [DllImport("user32")] public static extern IntPtr GetDC(IntPtr window);
                [DllImport("user32")] public static extern int ReleaseDC(IntPtr window, IntPtr dc);
                [DllImport("gdi32")] public static extern int GetDeviceCaps(IntPtr dc, int index);
"@
            $dc = $api::GetDC([IntPtr]::Zero)
            # The second one is for a program that does its own scaling, such as PowerShell ISE. It gets the real size (88: DPI)
            $scale = [Math]::Max($api::GetDeviceCaps($dc, 118) / $api::GetDeviceCaps($dc, 8), $api::GetDeviceCaps($dc, 88) / 96)
            [void]$api::ReleaseDC([IntPtr]::Zero, $dc)
            return [int]($scale * 100)
        }
        catch { Add-LogLine "The scaling of the screen is unknown: $($_.Exception.Message)" }
    }

    # Shows both settings for the game, and offers only what makes a difference on this PC.
    function Show-Compatibility {
        $exe = "$GAME_DIR\System\Gothic2.exe"
        if (-not (Test-Path -LiteralPath $exe)) { throw (Get-Text '{0} is missing. To get it back: {1}' 'System\Gothic2.exe' (Get-VerifyText)) }
        $mine = @(Get-CompatWord $exe 'CurrentUser')
        $all = $mine + @(Get-CompatWord $exe 'LocalMachine')
        $done = $false
        Write-Log (Get-Text 'Two settings of Windows for Gothic2.exe. The installer of Union sets them too. They are not from the game''s authors, and you only need them if there is a problem.')

        Write-Log ''
        $state = Get-DepState $exe
        if ($state -eq 'Off') { Write-Good (Get-Text 'DEP is off for the game. This memory protection can''t be the reason for a crash.') }
        else {
            Write-Bad (Get-Text 'DEP is on for the game. This memory protection can stop it with "Access Violation".')
            if ($state -eq 'Setting') {
                if ($WhatIfPreference -or (Read-YesNo (Get-Text '   Turn it off for Gothic2.exe? Only if the game crashes, because it is then less protected.'))) { Set-CompatWord $exe $COMPAT_NO_DEP; $done = $true }
            }
            elseif ($state -eq 'Protection') { Write-Log (Get-Text '   If the game crashes, turn it off: Windows Security > App & browser control > Exploit protection settings > Program settings > Add program to customize > Gothic2.exe > Data Execution Prevention (DEP) > Override system settings > Off') }
            else { Write-Log (Get-Text '   Windows is set to use DEP for all programs without exceptions, so it can''t be turned off for the game alone.') }
        }

        Write-Log ''
        $scale = Get-DisplayScale
        if ($COMPAT_HIGH_DPI -in $all) { Write-Good (Get-Text 'High DPI is on, so Windows does not enlarge the game.') }
        elseif ($all -match 'DPI') { Write-Log (Get-Text '   The scaling was chosen in the properties of Gothic2.exe. The script leaves that as it is.') }
        elseif ($scale -eq 100) { Write-Good (Get-Text 'Windows does not enlarge anything on this screen, so the game does not need High DPI.') }
        else {
            if ($scale) { Write-Log (Get-Text '   Everything on this screen is enlarged to {0}%. Windows may do that with the game too, and then it is blurry or too big for the screen.' $scale) }
            else { Write-Log (Get-Text '   If Windows enlarges the game, it is blurry or too big for the screen.') }
            if ($WhatIfPreference -or (Read-YesNo (Get-Text '   Turn High DPI on for Gothic2.exe? You do not need it if the picture is fine.'))) { Set-CompatWord $exe $COMPAT_HIGH_DPI; $done = $true }
        }

        $words = @($mine | Where-Object { $_ -in $COMPAT_NO_DEP, $COMPAT_HIGH_DPI })
        if ($words -and -not $done -and -not $WhatIfPreference) {
            Write-Log ''
            if (Read-YesNo (Get-Text '   Undo what is set for Gothic2.exe now ({0})?' ($words -join ', '))) { Set-CompatWord $exe -Remove $words }
        }
    }

    # ---- Languages of the game ----

    # Shows the languages on each branch, then the steps for the wanted one. Without a name, asks for it.
    function Show-LanguageAdvice([string]$Wanted) {
        if (Test-GogGame $GAME_DIR) { Show-GogLanguage; return }
        $choice = Get-SteamChoice $GAME_DIR
        Write-Log (Get-Text 'Looking up the current languages on Steam...')
        try { $list = @(Get-CurrentLanguage); $source = Get-Text 'Steam data from just now' }
        catch {
            $list = $GAME_LANGUAGES
            $source = Get-Text 'as of {0}' $GAME_LANGUAGES_DATE
            Write-LogWarning (Get-Text 'Could not get current data: {0} Showing what Steam had on {1}.' $_.Exception.Message $GAME_LANGUAGES_DATE)
        }
        $list = @($list)
        $lang = if ($Wanted) { Resolve-Language $Wanted $list }

        Write-Log ''
        Write-Log (Get-Text 'Languages on Steam, {0}' $source)
        $shown = @('public', 'crowdin', $OLD_BRANCH) + $choice.Branch | Select-Object -Unique
        $names = @($list | ForEach-Object { Get-Text $_.Name })
        $base = Get-Text 'base branch'
        $first = ($names | Measure-Object Length -Maximum).Maximum + 2
        $first = [Math]::Max(24, $first)
        $width = [Math]::Max(14, $base.Length + 2)
        $rows = @(, (@('', (Get-Text 'Language')) + ($shown -replace '^public$', $base)))
        for ($i = 0; $i -lt $list.Count; $i++) {
            $rows += , (@(('{0,3}.' -f ($i + 1)), $names[$i]) + @($shown | ForEach-Object { if ($list[$i].Branches -contains $_) { Get-Text 'yes' } else { '-' } }))
        }
        function Format-Row([string[]]$Cells) { $Cells[0].PadRight(5) + $Cells[1].PadRight($first) + -join ($Cells | Select-Object -Skip 2 | ForEach-Object { $_.PadRight($width) }) }
        foreach ($row in $rows) {
            Write-Host (Format-Row $row)
            Add-LogLine (Format-Row @($row | ForEach-Object { Get-English $_ }))
        }
        Write-Log ''
        $now = $list | Where-Object { $_.Id -eq $choice.Language } | ForEach-Object { Get-Text $_.Name }
        if ($now) { Write-Log (Get-Text 'Steam is set to: {0}, {1}' $now (Get-BranchName $choice.Branch)) }
        if (-not $lang) {
            $default = if ($now) { $now } else { Get-Text 'none' }
            $answer = "$(Read-Answer (Get-Text 'Number or name of the language you want to play in. Enter = {0}' $default))".Trim()
            if ($answer) { Add-LogLine "Language picked: $answer" }
            $lang = if ($answer) { Resolve-Language $answer $list } else { $list | Where-Object { $_.Id -eq $choice.Language } }
            Write-Log ''
        }
        if (-not $lang) {
            if ($MENU) { Write-Log (Get-Text 'For exact steps, choose this again and type a language.') }
            else { Write-Log (Get-Text 'For exact steps, add a language, such as -Language Spanish.') }
            return
        }

        $name = Get-Text $lang.Name
        $setLanguage = Get-Text 'Properties > General > Language: {0}' $name
        if ($lang.Branches -contains $choice.Branch) {
            if ($lang.Id -eq $choice.Language) {
                Write-Log (Get-Text '{0} is available on this branch. There is nothing to change.' $name) -ForegroundColor Green
                return
            }
            Write-Log (Get-Text '{0} is available on this branch. To switch, right-click the game in Steam:' $name)
            Write-Log "    $setLanguage"
        }
        else {
            $setBase = Get-Text 'Properties > Game Versions & Betas: {0}' 'Default Public Version'
            $ways = @()
            if ($lang.Branches -contains 'public') { $ways += , @((Get-Text 'Play in {0} on the base branch.' $name), $setBase, $setLanguage) }
            if ($lang.Branches -contains 'crowdin') {
                $ways += , @((Get-Text 'Play in {0} on the "crowdin" branch. It has the latest translations. Text that is not translated yet is in English.' $name), (Get-Text 'Properties > Game Versions & Betas: {0}' 'crowdin'), $setLanguage)
            }
            if ($lang.Branches -notcontains 'public') {
                $ways += , @((Get-Text 'Play in {0} on the base branch.' (Get-Text 'English')), $setBase, (Get-Text 'Properties > General > Language: {0}' (Get-Text 'English')))
            }
            if ($lang.Branches -contains $OLD_BRANCH) {
                $ways += , @((Get-Text 'Play the old version in {0}, without the 2.0 update.' $name), (Get-Text 'Properties > Game Versions & Betas: {0}' $OLD_BRANCH), $setLanguage)
            }
            Write-Log (Get-Text '{0} is not available on the {1}. Right-click the game in Steam and do one of these:' $name (Get-BranchName $choice.Branch)) -ForegroundColor Yellow
            for ($i = 0; $i -lt $ways.Count; $i++) {
                Write-Log "  $($i + 1). $($ways[$i][0])"
                foreach ($step in $ways[$i][1..2]) { Write-Log "       $step" }
            }
            Write-Log (Get-Text 'Back up your saves before you change the branch. A save may not work in another version.')
        }
        Write-Log (Get-Text 'When Steam has finished downloading, check the game files again.')
        if ((Read-SteamAppFile $GAME_DIR) -and (Read-YesNo (Get-Text 'Open the game''s properties in Steam now?'))) { Start-Program "steam://gameproperties/$APP_ID" }
    }

    # Returns the languages with the branches that have files right now, like $GAME_LANGUAGES.
    function Get-CurrentLanguage {
        $depots = (Read-WebText $STEAM_INFO_URL | ConvertFrom-Json).data.$APP_ID.depots
        $current = @(foreach ($depot in $depots.PSObject.Properties) {
                $id = [string]$depot.Value.config.language
                # Not from Valve, and shown on screen, so nothing but plain names
                if ($id -notmatch '^[a-z_]{1,30}\z') { continue }
                $branches = @(foreach ($m in $depot.Value.manifests.PSObject.Properties) {
                        if ([int64]$m.Value.size -gt 0) { $m.Name }
                    })
                $name = ($GAME_LANGUAGES | Where-Object { $_.Id -eq $id }).Name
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
        $lang = $List | Where-Object { $_.Id -eq $Text -or $_.Name -eq $Text -or (Get-Text $_.Name) -eq $Text }
        if (-not $lang -and $Text -match '^\d{1,2}$' -and [int]$Text -ge 1 -and [int]$Text -le $List.Count) { $lang = $List[[int]$Text - 1] }
        if (-not $lang) { throw (Get-Text 'Unknown language: {0}. Known: {1}' $Text (($List | ForEach-Object { Get-Text $_.Name }) -join ', ')) }
        return $lang
    }

    # Shows the languages of the GOG version, and how to switch.
    function Show-GogLanguage {
        $name = (Get-GogInfo $GAME_DIR).Language
        if ($name) { Write-Log (Get-Text '   Language of your GOG version: {0}' (Get-Text $name)) }
        Write-Log (Get-Text '   The GOG version has these languages: {0}' (@($GOG_LANGUAGES.Values | ForEach-Object { Get-Text $_ }) -join ', '))
        Write-Log (Get-Text '   To switch: in GOG Galaxy, open the game > button next to Play > Manage installation > Configure > Language.')
        Write-Log (Get-Text '   For the GOG version, see the news channel on the authors'' server.')
    }

    # ---- The list of the game's own files, from Steam or GOG ----

    # Makes sure there is a list for the installed game, and builds it if not. Without one, it throws.
    function Confirm-FileList {
        $exists = Test-Path -LiteralPath $LIST_FILE
        $header = if ($exists) {
            Get-Content -LiteralPath $LIST_FILE -Encoding UTF8 | Where-Object { $_ -match '^# (Manifests|GOG): ' } | Select-Object -First 1
        }
        $installed = @(Get-InstalledManifest $GAME_DIR) -join ', '
        $gog = Test-GogGame $GAME_DIR

        # A list without a header is from the player
        if ($exists -and (-not $header -or (-not $installed -and -not $gog))) {
            Write-LogWarning (Get-Text 'Could not confirm that the list matches this game version and language.')
            return
        }
        if ($gog) {
            $exact = Get-GogHeader (Get-GogInfo $GAME_DIR)
            if ($header -eq $exact) { return }
            $isRecent = "$header".StartsWith("$exact$GOG_NEWEST_MARK") -and (Get-Item -LiteralPath $LIST_FILE).LastWriteTime -gt (Get-Date).AddDays(-$GOG_NEWEST_DAYS)
            if (-not $isRecent) {
                # A no counts until the script is closed, except for the things that need the list
                $ask = -not $ASKED["GOG $GAME_DIR"] -or $CLEANUP -or -not $OPTIONS
                if ($ask) { Write-Log (Get-Text 'This is the GOG version. To find missing and unexpected files, the script has to know which files belong to your game. GOG has a list of them. It is a small download, less than 1 MB, and it does not change the game.') }
                if (-not $ask -or -not (Read-YesNo (Get-Text 'Download the list from GOG now?') -DefaultYes)) {
                    $ASKED["GOG $GAME_DIR"] = $true
                    throw (Get-Text 'There is no list from GOG for the installed version.')
                }
                Update-FileList
            }
            $newest = Get-NewestListVersion
            if ($newest) { Write-LogWarning (Get-Text 'There is no list for your version of the game, so the script uses the one for the newest version on GOG: {0}. If you have another version, the result may be wrong.' $newest) }
            return
        }
        if (-not $exists -and -not $installed) {
            throw (Get-Text '{0} does not exist, and it can''t be built because Steam has no data for {1}' $LIST_FILE $GAME_DIR)
        }
        if ($header -eq "# Manifests: $installed") { return }

        # With the wrong list, valid game files could look unexpected. There is no question, because this
        # only reads Steam's data on this PC and writes the script's own file.
        if ($exists) { Write-Log (Get-Text 'The game has another version, language or DLC than at the last check. So the script reads again from Steam''s data on this PC which files belong to it.') }
        else { Write-Log (Get-Text 'To find missing and unexpected files, the script has to know which files belong to your game. It reads this from Steam''s data on this PC.') }
        Update-FileList
    }

    function Update-FileList {
        if (Test-GogGame $GAME_DIR) {
            $info = Get-GogInfo $GAME_DIR
            $header = Get-GogHeader $info
            $builds = @((Read-WebText $GOG_BUILDS_URL | ConvertFrom-Json).items)
            $build = $builds | Where-Object { $info.Build -and "$($_.build_id)" -eq $info.Build } | Select-Object -First 1
            if (-not $build) {
                # An old version, or GOG's files in the game folder do not say which one it is. Branches are for tests
                # and old versions.
                $build = $builds | Where-Object { $_.link -and -not $_.branch } | Sort-Object date_published -Descending | Select-Object -First 1
                if (-not $build) { throw (Get-Text 'There is no list from GOG for the installed version.') }
                $header += $GOG_NEWEST_MARK + ("$($build.version_name), build $($build.build_id)" -replace '[^\w .,()-]')
            }
            Save-FileList $header (Get-GogFile $build $info)
            return
        }
        $manifests = @(Get-InstalledManifest $GAME_DIR)
        if ($manifests.Count -eq 0) { throw "No installed depots found in appmanifest_$APP_ID.acf for $GAME_DIR" }
        $cache = Join-Path (Get-SteamDir) 'depotcache'
        $all = @(foreach ($manifest in $manifests) {
                $path = Join-Path $cache "$manifest.manifest"
                if (-not (Test-Path -LiteralPath $path)) {
                    throw (Get-Text 'Steam''s data about the files of your game is not complete on this PC. Run ''Verify integrity of game files'' in Steam, then try again. Missing: {0}' $path)
                }
                $files = @(Read-DepotManifest $path)
                Add-LogLine "Depot ${manifest}: $($files.Count) files"
                $files.Path
            })
        Save-FileList "# Manifests: $($manifests -join ', ')" $all
    }

    function Save-FileList([string]$Header, [string[]]$Paths) {
        $all = New-Object 'System.Collections.Generic.SortedSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($path in $Paths) { [void]$all.Add($path) }
        if ($all.Count -eq 0) { throw 'The manifests contain no files; the list was not written.' }
        [IO.File]::WriteAllLines($LIST_FILE, [string[]](@('# Expected files, relative to the game directory. Generated by ArcholosTroubleshooting.ps1.', $Header) + @($all)))
        Add-LogLine "Wrote $($all.Count) paths to $LIST_FILE"
        Write-Log (Get-Text 'Done. Files that belong to your game: {0}' $all.Count) -ForegroundColor Green
    }

    # Returns which version the list is for, if that is only GOG's newest one instead of the installed one.
    # Such a list is good enough for a check. But a cleanup could move files that belong to the game.
    function Get-NewestListVersion {
        foreach ($line in (Get-Content -LiteralPath $LIST_FILE -Encoding UTF8)) {
            if ($line -match "^# GOG: .+$GOG_NEWEST_MARK(.+)") { return $Matches[1] }
        }
    }

    function Read-ListFile([string]$Path) {
        Get-Content -LiteralPath $Path -Encoding UTF8 |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -and -not $_.StartsWith('#') } |
            ForEach-Object { $_.Replace('/', '\') }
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
                    # From field 6 on, there is one for each MB of the file. All of them would take a second.
                    foreach ($f in (Read-ProtoField $bytes $entry.Start ($entry.Start + $entry.Length) -StopAt 6)) {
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

    # Minimal protobuf reader: emits the fields found between Start and End. With StopAt, only the ones before
    # that number, because Steam writes them in order.
    function Read-ProtoField([byte[]]$Bytes, [int]$Start, [int]$End, [int]$StopAt) {
        $p = $Start
        while ($p -lt $End) {
            $tag = Read-Varint $Bytes ([ref]$p)
            if ($StopAt -and ($tag -shr 3) -ge $StopAt) { return }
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

    # Compares game files with Steam's own checksums. Returns three lists of paths: Known are the ones that
    # could be compared, and Changed those that are different or missing. Replaced is Changed without text
    # files, because the game and the player change their settings in them.
    function Compare-SteamFile([string[]]$Paths) {
        $result = [PSCustomObject]@{ Known = @(); Changed = @(); Replaced = @() }
        try { $cache = Join-Path (Get-SteamDir) 'depotcache' } catch { return $result }
        foreach ($manifest in (Get-InstalledManifest $GAME_DIR)) {
            $manifestPath = Join-Path $cache "$manifest.manifest"
            if (-not (Test-Path -LiteralPath $manifestPath)) { continue }
            try { $files = @(Read-DepotManifest $manifestPath) } catch { Write-LogWarning $_.Exception.Message; continue }
            foreach ($file in $files) {
                if (-not $file.Sha1 -or $file.Path -notin $Paths) { continue }
                $local = Join-Path $GAME_DIR $file.Path
                try { $same = (Test-Path -LiteralPath $local) -and (Get-Hash $local 'SHA1') -eq $file.Sha1 }
                catch { Write-ReadWarning $local $_; continue }
                $result.Known += $file.Path
                if (-not $same) { $result.Changed += $file.Path }
            }
        }
        $result.Replaced = @($result.Changed | Where-Object { $_ -notmatch '\.(ini|d|txt)$' })
        return $result
    }

    # Returns the files of a GOG version, in the language and with the DLC that are installed.
    function Get-GogFile($Build, $Info) {
        $depots = @(foreach ($depot in (Read-GogData ("$($Build.link)" -replace '.*/')).depots) {
                if ($depot.isGogDepot) { continue }    # only GOG's own files about the installation
                $paths = @((Read-GogData $depot.manifest).depot.items | Where-Object { $_.type -eq 'DepotFile' } | ForEach-Object { "$($_.path)".Replace('/', '\') })
                foreach ($path in $paths) { if ($path -match '^\\|:|(^|\\)\.\.(\\|\z)' -or -not $path) { throw "a file is outside its folder: $path" } }
                [PSCustomObject]@{ Product = "$($depot.productId)"; Codes = @($depot.languages); Paths = $paths; There = [bool]($paths | Where-Object { Test-Path -LiteralPath (Join-Path $GAME_DIR $_) }) }
            })
        # Some depots are for one language or a DLC. The files on this PC are the best sign for what is
        # installed, because GOG's information about the language is not always right. So a file of the game is
        # never unexpected, whatever the language.
        $codes = @($depots.Codes | Where-Object { $_ -ne '*' } | Select-Object -Unique)
        $ofLanguage = @($depots | Where-Object { $_.Codes -notcontains '*' -and @($_.Codes).Count -lt $codes.Count })
        foreach ($depot in $depots) {
            $wanted = $depot.Product -in $Info.Products
            if ($depot -in $ofLanguage) {
                $wanted = $wanted -and -not ($ofLanguage | Where-Object { $_.There }) -and ($Info.Codes | Where-Object { $depot.Codes -like "$_*" })
            }
            if ($wanted -or $depot.There) { $depot.Paths }
        }
    }

    # Downloads one of GOG's data files and returns what is in it. The name is the MD5 of the file. It has
    # JSON, packed with zlib: two bytes, then what .NET calls Deflate.
    function Read-GogData([string]$Id) {
        if ($Id -notmatch '^[0-9a-f]{32}\z') { throw "Not a name of a GOG data file: $Id" }
        $url = "$GOG_DATA_URL$($Id.Substring(0, 2))/$($Id.Substring(2, 2))/$Id"
        $file = Save-WebFile $url $Id
        Assert-Hash $file $Id $url 'MD5'
        $stream = [IO.File]::OpenRead($file)
        try {
            $stream.Position = 2
            $unpacked = New-Object IO.Compression.DeflateStream -ArgumentList $stream, ([IO.Compression.CompressionMode]::Decompress)
            return (New-Object IO.StreamReader($unpacked, [Text.Encoding]::UTF8)).ReadToEnd() | ConvertFrom-Json
        }
        finally { $stream.Dispose() }
    }

    # Returns the line of the list that says for which installation of the GOG version it was made.
    function Get-GogHeader($Info) {
        $build = if ($Info.Build) { $Info.Build } else { 'unknown' }
        return "# GOG: build $build, products $($Info.Products -join ' '), languages $($Info.Codes -join ' ')"
    }

    # ---- Backup and the System folder ----

    # Moves or copies a game file to the backup folder, keeping its relative path.
    function Backup-GameFile([string]$RelativePath, [string]$Group, [switch]$Move) {
        $source = Join-Path $GAME_DIR $RelativePath
        $target = Join-Path (Join-Path $BACKUP_DIR $Group) $RelativePath
        [void][IO.Directory]::CreateDirectory((Split-Path $target -Parent))
        if ($Move) { Move-Item -LiteralPath $source -Destination $target -Force }
        else { Copy-Item -LiteralPath $source -Destination $target -Force }
    }

    # Removes the folder and its parents, up to the game directory, for as long as they are empty. The player may
    # have deleted some of them already.
    function Remove-EmptyDir([string]$Dir) {
        while ($Dir.Length -gt $GAME_DIR.Length) {
            if (Test-Path -LiteralPath $Dir) {
                if (Get-ChildItem -LiteralPath $Dir -Force | Select-Object -First 1) { return }
                try { [IO.Directory]::Delete($Dir) } catch { return }    # a leftover empty folder is harmless
            }
            $Dir = [IO.Path]::GetDirectoryName($Dir)
        }
    }

    function Test-SystemZip([string]$Dir) { return $Dir -and (Test-Path -LiteralPath (Join-Path $Dir 'system.zip') -PathType Leaf) }

    # Names the game's own files in System that were replaced. If there are none and there is no system.zip, offers
    # to make one. Only the game's own files go in, and only if they are the originals, so that a restore never
    # brings a replaced file back.
    function Save-SystemDir {
        $files = @(Read-ListFile $LIST_FILE | Where-Object { $_ -like 'System\*' })
        $steam = Compare-SteamFile $files
        # Missing files have been reported already
        $gone = @($files | Where-Object { -not (Test-Path -LiteralPath (Join-Path $GAME_DIR $_)) })
        $replaced = @($steam.Replaced | Where-Object { $_ -notin $gone }) -join ', '
        if ($replaced -and (Test-SystemZip $GAME_DIR)) {
            Write-LogWarning (Get-Text 'These files are not the ones from Steam: {0}. To get the originals, run ''Verify integrity of game files'' in Steam.' $replaced)
            Write-Hint (Get-Text 'Or, to restore them from your system.zip,') 'RestoreSystem'
        }
        elseif ($replaced) { Write-LogWarning (Get-Text 'These files are not the ones from Steam: {0}. To get the originals, run ''Verify integrity of game files'' in Steam. After that, the check offers to save the System folder.' $replaced) }
        # Only offered if the player has chosen the check in the menu. A backup is not what somebody needs first
        # whose game does not start. Without Steam's data nothing can be compared, so nothing is saved.
        if ($replaced -or $gone -or -not $FROM_MENU -or -not $files -or (Test-SystemZip $GAME_DIR) -or $ASKED[$GAME_DIR] -or ($files | Where-Object { $_ -notin $steam.Known })) { return }

        $ASKED[$GAME_DIR] = $true
        Write-Log ''
        Write-Log (Get-Text 'There is no system.zip yet. It is a backup of the game''s clean System files, to restore them if a mod replaces them.')
        Write-Log (Get-Text 'The programs are the original ones from Steam. Settings such as Gothic.ini are saved as they are now. Mods, plugins and the renderer are left out.')
        # Enter means yes: the programs were compared above, and the zip changes nothing in the game. Whether
        # the game works does not matter here, and a new player can't know it.
        if (-not (Read-YesNo (Get-Text 'Create system.zip now? Answer no if you think that files in System were changed.') -DefaultYes)) {
            Write-Log (Get-Text 'Nothing was saved. The check offers it again the next time you start the script.')
            return
        }
        $path = Join-Path $GAME_DIR 'system.zip'
        try {
            Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
            $zip = [IO.Compression.ZipFile]::Open("$path.new", 'Create')
            try { foreach ($file in $files) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, (Join-Path $GAME_DIR $file), $file.Replace('\', '/')) } }
            finally { $zip.Dispose() }
            Move-Item -LiteralPath "$path.new" -Destination $path
            Write-Log (Get-Text 'Saved {0} files to {1}' $files.Count $path) -ForegroundColor Green
        }
        catch { Write-LogWarning (Get-Text 'system.zip was not made: {0}' $_.Exception.Message) }
        finally { if (Test-Path -LiteralPath "$path.new") { Remove-Item -LiteralPath "$path.new" -Force } }
    }

    function Restore-SystemDir {
        $zipPath = Join-Path $GAME_DIR 'system.zip'
        if (-not (Test-Path -LiteralPath $zipPath -PathType Leaf)) { throw (Get-Text '{0} does not exist.' $zipPath) }
        Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

        $staging = Join-Path ([IO.Path]::GetTempPath()) ('archolos-system-' + [guid]::NewGuid().ToString('N'))
        $zip = [IO.Compression.ZipFile]::OpenRead($zipPath)
        try {
            $files = @()
            $systemRoot = Join-Path $GAME_DIR 'System\'
            foreach ($entry in $zip.Entries) {
                $name = $entry.FullName.Replace('/', '\')
                if ($name -notlike 'system\*' -or $name.EndsWith('\')) { continue }
                $full = [IO.Path]::GetFullPath((Join-Path $GAME_DIR $name))
                if (-not $full.StartsWith($systemRoot, [StringComparison]::OrdinalIgnoreCase)) {
                    throw "system.zip has an entry that points outside the System folder: $name"
                }
                $files += [PSCustomObject]@{ Entry = $entry; Path = $full.Substring($GAME_DIR.Length + 1) }
            }
            if ($files.Count -eq 0) { throw (Get-Text 'system.zip has no files in a top-level System folder.') }
            if (-not $PSCmdlet.ShouldProcess($systemRoot, "Unpack $($files.Count) files from system.zip")) { return }

            # Unpack everything first, so a damaged zip can't leave System half restored.
            foreach ($file in $files) {
                $staged = Join-Path $staging $file.Path
                [void][IO.Directory]::CreateDirectory((Split-Path $staged -Parent))
                [IO.Compression.ZipFileExtensions]::ExtractToFile($file.Entry, $staged, $true)
            }
            foreach ($file in $files) {
                $target = Join-Path $GAME_DIR $file.Path
                if (Test-Path -LiteralPath $target) { Backup-GameFile $file.Path 'overwritten' }
                [void][IO.Directory]::CreateDirectory((Split-Path $target -Parent))
                Copy-Item -LiteralPath (Join-Path $staging $file.Path) -Destination $target -Force
                Add-LogLine "RESTORED   $($file.Path)"
            }
            Write-Log (Get-Text 'Restored {0} files from system.zip' $files.Count) -ForegroundColor Green
            $replaced = (Compare-SteamFile $files.Path).Replaced
            if ($replaced) { Write-LogWarning (Get-Text 'These files from system.zip are not the ones from Steam: {0}. The zip may be from another version of the game. If so, delete it, run ''Verify integrity of game files'' in Steam and check again. The check then offers to make a new one.' ($replaced -join ', ')) }
        }
        finally {
            $zip.Dispose()
            if (Test-Path -LiteralPath $staging) { Remove-Item -LiteralPath $staging -Recurse -Force }
        }
    }

    # ---- Check and cleanup ----

    # Compares the names of the files in the game folder with the list, and reports the differences. With Move,
    # it also moves the unexpected files out. Returns whether nothing is missing or unexpected at the end.
    function Test-GameFile([switch]$Move) {
        $expected = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($path in (Read-ListFile $LIST_FILE)) { [void]$expected.Add($path) }
        if ($expected.Count -eq 0) { throw "$LIST_FILE contains no paths." }

        $ignoredPatterns = @(New-PatternList ($IGNORED_WARNINGS + $IGNORE + $(if (Test-GogGame $GAME_DIR) { $GOG_FILES })))
        $generatedPatterns = @(New-PatternList $GENERATED_FILES)

        # An unreadable folder stops the check, so it can't be mistaken for a clean result.
        $actual = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($file in (Get-ChildItem -LiteralPath $GAME_DIR -Recurse -File -Force)) {
            [void]$actual.Add($file.FullName.Substring($GAME_DIR.Length + 1))
        }

        $extras = @(Get-Extra)
        $extraFiles = New-Object 'System.Collections.Generic.HashSet[string]' ([StringComparer]::OrdinalIgnoreCase)
        foreach ($file in $extras.Files) { if ($file) { [void]$extraFiles.Add($file.Path) } }
        # A DirectX 11 renderer keeps its settings here, and may add files while the game runs
        if ((Get-InstalledRenderer).Name -in $DX11_RENDERERS) { $ignoredPatterns += New-PatternList 'System\GD3D11\*' }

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
        if (-not ($STEPS -and $Move)) {
            $shortened = $false
            if ($missing) { $shortened = Show-Finding 'MISSING' $missing Red }
            if ($unexpected) { $shortened = (Show-Finding 'UNEXPECTED' $unexpected Yellow) -or $shortened }
            if ($shortened) { Write-Host (Get-Text 'Full list: {0}' $LOG_FILE) }

            Write-Log ''
            Write-Log (Get-Text 'Game directory: {0}' $GAME_DIR)
            Write-Log (Get-Text 'Expected: {0}  Missing: {1}  Unexpected: {2}  Ignored: {3}  Created by the game: {4}' $expected.Count $missing.Count $unexpected.Count $ignored $generated.Count)
        }
        if ($extras) { Write-Log (Get-Text 'Installed extras: {0}' ($extras.Name -join ', ')) }
        foreach ($extra in $extras) {
            $gone = @($extra.Files | Where-Object { -not $actual.Contains($_.Path) }).Count
            if ($gone) { Write-LogWarning (Get-Text '{0} is incomplete: {1} of its {2} files are missing. Install or uninstall it again.' $extra.Name $gone (@($extra.Files).Count)) }
        }

        $remaining = $unexpected.Count
        $isNewestOnly = [bool](Get-NewestListVersion)
        # The menu and the steps offer to move files if there are any
        $FILE_COUNT.Unexpected = if ($isNewestOnly) { 0 } else { $remaining }
        $FILE_COUNT.Created = $generated.Count
        $toMove = $unexpected + $generated
        $keepText = Get-Text 'No files are moved with this list, because some of them could belong to your version of the game. Update or repair the game, then check again.'
        if ($Move -and $toMove.Count -gt 0) {
            if ($isNewestOnly) { throw $keepText }
            $present = @($expected | Where-Object { $actual.Contains($_) }).Count
            if ($present -lt $expected.Count * $CLEANUP_MIN_SHARE) {
                throw (Get-Text 'Too many expected files are missing, so this may not be Archolos. Check the game directory, or let Steam or GOG Galaxy repair the game first. Cleanup was skipped.')
            }
            # One question for all files: a line per file would be unreadable with -WhatIf
            if ($PSCmdlet.ShouldProcess($GAME_DIR, "Move $($toMove.Count) files (unexpected: $($unexpected.Count), created by the game: $($generated.Count)) to $BACKUP_DIR")) {
                foreach ($path in $toMove) {
                    Backup-GameFile $path 'unexpected' -Move
                    Add-LogLine "MOVED      $path"
                    Remove-EmptyDir ([IO.Path]::GetDirectoryName((Join-Path $GAME_DIR $path)))
                }
                $remaining = 0
                $FILE_COUNT.Unexpected = 0
                Write-Log (Get-Text 'Moved {0} files out of the game directory (unexpected: {1}, created by the game: {2})' $toMove.Count $unexpected.Count $generated.Count) -ForegroundColor Green
            }
        }

        if ($missing) { Write-Log (Get-Text 'To get missing files back: {0}' (Get-VerifyText)) }
        # The steps say themselves what comes next
        $blocked = @($missing | Where-Object { $_ -in $EXCLUDED_FILES })
        if ($blocked -and -not $STEPS) {
            Write-Hint (Get-Text 'Windows Defender may have removed {0}. To stop that (step 3),' ($blocked -join ', ')) 'Steps'
        }
        if ($remaining -gt 0 -and -not $Move -and -not $STEPS) {
            Write-Log (Get-Text 'If the game works, you can leave unexpected files where they are. They do not belong to the game, for example mods or leftovers.')
            if (-not $isNewestOnly) {
                Write-Hint (Get-Text 'To move unexpected files out, close the game and') 'Cleanup'
                if (-not $MENU) { Write-Log (Get-Text 'To preview it, add -WhatIf to that command.') }
            }
        }
        if ($remaining -gt 0 -and $isNewestOnly) { Write-Log $keepText }
        if ($missing.Count + $remaining -gt 0) { return $false }
        Write-Log (Get-Text 'OK: no missing or unexpected files.') -ForegroundColor Green
        if (-not $OPTIONS) { Write-Hint (Get-Text 'If the game still has problems, go through the recommended setup from its authors. To start it,') 'Steps' }
        return $true
    }

    # Logs every path. On screen, a folder with many of them becomes one line.
    # Returns whether any lines were left out on screen.
    function Show-Finding([string]$Kind, [string[]]$Paths, [ConsoleColor]$Color) {
        foreach ($path in $Paths) { Add-LogLine ('{0,-11}{1}' -f $Kind, $path) }
        $label = if ($Kind -eq 'MISSING') { Get-Text 'MISSING' } else { Get-Text 'UNEXPECTED' }
        $label = $label.PadRight([Math]::Max(11, $label.Length + 1))
        $shortened = $false
        # Up to two folder levels: "System\GD3D11\", "System\" or "" for the game directory itself
        $groups = $Paths | Group-Object {
            $parts = $_.Split('\')
            -join ($parts | Select-Object -First ([Math]::Min(2, $parts.Count - 1)) | ForEach-Object { "$_\" })
        }
        foreach ($group in $groups) {
            $isSubfolder = $group.Name.Split('\').Count -gt 2
            $limit = if ($isSubfolder) { $MAX_LINES_SUBFOLDER } else { $MAX_LINES_FOLDER }
            # Without a log, the screen is the only place that has the full list
            if ($group.Count -le $limit -or $LOG_STATE.Failed) {
                foreach ($path in $group.Group) { Write-Host "$label$path" -ForegroundColor $Color }
                continue
            }
            $shortened = $true
            $name = if ($group.Name) { $group.Name } else { Get-Text 'the game folder' }
            $text = if ($isSubfolder) { Get-Text '{0} ({1} files)' $name $group.Count } else { Get-Text '{0} ({1} files, not counting subfolders)' $name $group.Count }
            Write-Host "$label$text" -ForegroundColor $Color
        }
        return $shortened
    }

    function New-PatternList([string[]]$Patterns) {
        foreach ($p in $Patterns) { New-Object System.Management.Automation.WildcardPattern($p.Replace('/', '\'), 'IgnoreCase') }
    }

    function Test-Pattern([string]$Path, $Patterns) {
        foreach ($p in $Patterns) { if ($p.IsMatch($Path)) { return $true } }
        return $false
    }

    # Says what a cleanup would move, as the last check has found it. The question comes right after this.
    function Show-MoveInfo([string]$Indent) {
        Write-Log "$Indent$(Get-Text 'Unexpected files: {0}. This includes mods that you added yourself.' $FILE_COUNT.Unexpected)"
        if ($FILE_COUNT.Created) { Write-Log "$Indent$(Get-Text 'Created by the game: {0}, for example plugins that it unpacked to Data\$Templates$. They may be out of date, and the game creates them again.' $FILE_COUNT.Created)" }
    }

    # ---- Menu ----

    # Shows the menu until the user closes it. Returns the exit code of the last run.
    function Start-Menu([int]$LastResult) {
        $folder = $GAME_DIR    # for all choices, until the player picks another one here
        :menu while ($true) {
            $names = @($MENU_ITEMS.Keys | Where-Object { $_ -ne 'Cleanup' -or $FILE_COUNT.Unexpected })
            $item = Select-MenuItem $MENU_ITEMS $names (Get-Text 'What do you want to do?') (Get-Text 'Number, or Enter to close')
            if (-not $item) { return $LastResult }
            if ($item -eq 'More') {
                $names = @($MORE_ITEMS.Keys | Where-Object { $_ -ne 'RestoreSystem' -or (Test-SystemZip $folder) })
                $item = Select-MenuItem $MORE_ITEMS $names (Get-Text 'More options:') (Get-Text 'Number, or Enter to go back')
                if (-not $item) { continue menu }
                if ($item -eq 'ScriptLanguage') { Select-ScriptLanguage; continue menu }
            }

            $choice = @{ $item = $true }
            switch ($item) {
                'Check' { $choice = @{} }
                'Cleanup' {
                    Show-MoveInfo
                    if (-not (Read-YesNo (Get-Text 'Move all of these to a backup folder next to the game?'))) { continue menu }
                }
                'Uninstall' { $choice.Uninstall = '?' }
                'RestoreSystem' {
                    if (-not (Read-YesNo (Get-Text 'This replaces files in System with the ones in system.zip. The replaced files go to a backup folder. Go on?'))) { continue menu }
                }
                'GameDir' {
                    $path = "$(Read-Answer (Get-Text 'Full path of the game folder'))".Trim(' "''')
                    if (-not $path) { continue menu }
                    # A wrong folder must not replace a good one. The path can be anything, also not a path at all
                    $isGame = try { [bool]($GAME_MARKERS | Where-Object { Test-Path -LiteralPath (Join-Path $path $_) }) } catch { $false }
                    if (-not $isGame) {
                        Write-Host (Get-Text 'Archolos was not found in this folder: {0}. Nothing was changed.' $path) -ForegroundColor Yellow
                        continue menu
                    }
                    $folder = $path
                    $FILE_COUNT.Unexpected = 0
                    $choice = @{}
                }
            }
            Write-Host ''
            # Starts the whole script again, with the options of this run and the choice. The braces are a scope of
            # their own, so the choice is forgotten afterwards.
            $LastResult = & {
                Set-Variable GameDir $folder
                foreach ($name in $choice.Keys) { Set-Variable $name $choice[$name] }
                & $BODY -FROM_MENU
            }
        }
    }

    # Shows a list of menu items. Returns the picked one, or nothing for Enter.
    function Select-MenuItem($Items, [string[]]$Names, [string]$Title, [string]$Question) {
        Write-Host "`n$Title"
        for ($i = 0; $i -lt $Names.Count; $i++) {
            Write-Host ('{0,3}. {1}' -f ($i + 1), (Get-Text $Items[$Names[$i]]))
        }
        $number = Read-Choice $Question $Names.Count
        if ($number) { return $Names[$number - 1] }
    }

    # ==== Start ====

    # Does what the options ask for. Returns the exit code: 0 = clean, 1 = findings are left, 2 = not checked.
    function Invoke-Run {
        # These do one thing and end
        if ($STEPS) { Show-Step; return 0 }
        if ($LANGUAGE) { Show-LanguageAdvice $OPTION_WORDS; return 0 }
        if ($COMPATIBILITY) { Show-Compatibility; return 0 }
        if ($UNPACK_TO) { Expand-Renderer (Resolve-Renderer $OPTION_WORDS); return 0 }
        # The second one warns if the list is not for the installed version
        if ($UPDATE_LIST) { Update-FileList; Confirm-FileList; return 0 }
        if ($PLUGIN_CONFIG) {
            # The game writes Gothic.ini when it closes, and would undo this
            if (-not $WhatIfPreference) { Assert-GameClosed }
            Install-PluginConfig $OPTION_WORDS
            return 0
        }

        # What to install. The player picks it before anything else happens
        $picked = @(if ($PLUGINS) { Select-Plugin $OPTION_WORDS })
        $pickedTools = @(if ($TOOLS) { Select-Tool $OPTION_WORDS })
        $pickedRenderer = if ($RENDERER) { Select-Renderer $OPTION_WORDS }
        $withSettings = $false
        if ($RECOMMENDED_EXTRAS) {
            $choice = Select-RecommendedExtra $OPTION_WORDS
            $picked = $choice.Plugins
            $pickedTools = $choice.Tools
            $pickedRenderer = if ($choice.Renderer) { Confirm-Renderer $RENDERERS[0] }
            $withSettings = $choice.Settings
        }
        $install = $PLUGINS -or $TOOLS -or $RENDERER -or $RECOMMENDED_EXTRAS
        if ($install -and -not $picked -and -not $pickedTools -and -not $pickedRenderer -and -not $withSettings) { Write-Log (Get-Text 'Nothing was installed.'); return 0 }

        $changes = $install -or $CLEANUP -or $RESTORE_SYSTEM -or $UNINSTALL
        if ($changes -and -not $WhatIfPreference) { Assert-GameClosed }
        if ($WhatIfPreference -and -not $changes) {
            Write-LogWarning '-WhatIf does nothing on its own. Use it together with an option that changes files, such as -Cleanup.'
        }
        $state = Get-LanguageState
        if ($state -and -not $state.HasFiles) {
            Write-LogWarning (Get-Text 'Steam is set to {0}, but the {1} has no files for it.' $state.Name $state.Branch)
            Write-Log (Get-Text 'If the game says that it can''t find GOTHIC.DAT, this can be the reason.')
            Write-Hint (Get-Text 'For the ways to fix this,') 'Language'
        }
        Show-RuntimeWarning 'game' (Get-SystemDll)
        if (-not $changes) { Show-DepWarning; Show-SettingsWarning }

        # Only the check and the cleanup need the list. Without it, nothing is moved out of the game folder.
        $hasList = $true
        try { Confirm-FileList }
        catch {
            if ($CLEANUP -or (-not $changes -and -not $ASKED["GOG $GAME_DIR"])) { throw }
            $hasList = $false
            Write-LogWarning (Get-Text 'The game files are not checked. {0}' $_.Exception.Message)
        }

        if ($UNINSTALL) { Uninstall-Extra $UNINSTALL }
        if ($RESTORE_SYSTEM) { Restore-SystemDir }
        $before = @(Get-Extra | ForEach-Object { $_.Name })
        # Plugins, tools and the renderer do not need each other, so a failed one does not stop the rest
        if ($picked -or $pickedTools) { Write-Log (Get-Text 'Plugins and tools run their own code inside the game. This script checks where they come from, not what they do.') }
        $failed = @(if ($picked) { Install-Plugin $picked }) + @(if ($pickedTools) { Install-Tool $pickedTools })
        $notInstalled = if ($failed) { Get-Text 'Not installed: {0}. See the reasons above.' ($failed -join ', ') }
        if ($failed -and -not $pickedRenderer) { throw $notInstalled }
        if ($pickedRenderer) { Install-Renderer $pickedRenderer $OPTION_WORDS -HasList:($hasList -and -not (Get-NewestListVersion)) }

        # The settings are for what was installed, also if one of the plugins failed. All of it works without them.
        $newSettings = $false
        try {
            if ($withSettings) { $newSettings = Install-BaseConfig -WithRenderer:([bool]$pickedRenderer) }
            # For an update of the same renderer, there was the question already
            elseif ($pickedRenderer -and -not $pickedRenderer.NotDx11 -and -not $WhatIfPreference -and (Get-InstalledRenderer).Name -eq $pickedRenderer.Name -and
                ($RECOMMENDED_EXTRAS -or $pickedRenderer.Name -notin $before)) { [void](Install-BaseConfig -RendererOnly) }
        }
        catch {
            if (-not $picked -and -not $pickedRenderer) { throw }
            Write-LogWarning (Get-Text 'HRY''s base settings were not put in. {0}' $_.Exception.Message)
        }
        # The base settings have none for plugins. And for an update of single plugins, there was the question already
        $withConfig = @(Get-ConfigurablePlugin | Where-Object { $newSettings -or ($_ -in $picked.Name -and ($RECOMMENDED_EXTRAS -or $_ -notin $before)) })
        if ($withConfig -and -not $WhatIfPreference) {
            try { Install-PluginConfig ($withConfig -join ',') -Offer -NewFile:$newSettings }
            catch { Write-LogWarning (Get-Text 'HRY''s settings for the plugins were not added. {0}' $_.Exception.Message) }
        }
        if ($failed) { throw $notInstalled }

        if (-not $hasList) { return $(if ($changes) { 0 } else { 2 }) }
        $clean = Test-GameFile -Move:$CLEANUP
        if ($MENU -and -not $OPTIONS) { Save-SystemDir }
        return $(if ($clean) { 0 } else { 1 })
    }

    if ($HELP -or ($UNKNOWN -match '^(--?|/)?(help|h|\?)$')) { Write-Host $HELP_TEXT; return 0 }
    # These options can have words after them. PowerShell has no option type for that, so they are in $UNKNOWN.
    if ($LANGUAGE -or $RECOMMENDED_EXTRAS -or $PLUGINS -or $PLUGIN_CONFIG -or $RENDERER -or $RENDERER_PLUGINS -or $TOOLS) { $OPTION_WORDS = $UNKNOWN -join ' '; $UNKNOWN = $null }
    if ($UNKNOWN) {
        Write-Host "ERROR: Unknown option: $($UNKNOWN -join ' '). Run with -Help to see the options." -ForegroundColor Red
        return 2
    }
    # Web requests work differently in PowerShell 7
    if ($PSVersionTable.PSVersion.Major -ne 5) {
        Write-Host "ERROR: This is PowerShell $($PSVersionTable.PSVersion), but the script needs Windows PowerShell 5.1, which is part of Windows. Open `"Windows PowerShell`" from the Start menu and run the script there." -ForegroundColor Red
        return 2
    }

    # "powershell -File" passes a comma-separated list as one text
    $IGNORE = @($IGNORE | ForEach-Object { "$_".Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $UNINSTALL = @($UNINSTALL | ForEach-Object { "$_".Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    try {
        if (-not $PSScriptRoot) { [void][IO.Directory]::CreateDirectory($DATA_DIR) }
        if (-not $LIST_FILE) { $LIST_FILE = Join-Path $DATA_DIR $DEFAULT_LIST_FILE }
        if (-not $LOG_FILE) { $LOG_FILE = Join-Path $DATA_DIR $DEFAULT_LOG_FILE }
        $LIST_FILE = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($LIST_FILE)
        $LOG_FILE = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($LOG_FILE)
        if ($UNPACK_TO) { $UNPACK_TO = $PSCmdlet.GetUnresolvedProviderPathFromPSPath($UNPACK_TO) }

        $OPTIONS = @('UpdateList', 'Cleanup', 'RestoreSystem', 'Steps', 'RecommendedExtras', 'Language', 'Plugins', 'PluginConfig', 'Renderer', 'RendererPlugins', 'Tools', 'Compatibility', 'UnpackTo', 'Uninstall', 'WhatIfPreference' |
                Where-Object { Get-Variable $_ -ValueOnly } | ForEach-Object { '-' + $_.Replace('Preference', '') })
        if ($RENDERER_PLUGINS) { $RENDERER = $true }    # the same, with one more question
        Add-LogLine "=== Run started $($OPTIONS -join ' ')".TrimEnd()
        # The menu needs someone at the keyboard
        $MENU = $FROM_MENU -or -not ($OPTIONS -or [Console]::IsInputRedirected -or [Console]::IsOutputRedirected)
        if (-not $FROM_MENU) { Initialize-ScriptLanguage }

        # Options that do not go together
        if (($STEPS -or $LANGUAGE) -and $OPTIONS.Count -gt 1) { throw "Run $(if ($STEPS) { '-Steps' } else { '-Language' }) on its own." }
        if ($UPDATE_LIST -and $OPTIONS.Count -gt 1) { throw 'Run -UpdateList on its own.' }
        if ($PLUGIN_CONFIG -and ($OPTIONS | Where-Object { $_ -notin '-PluginConfig', '-WhatIf' })) { throw 'Run -PluginConfig on its own.' }
        if ($COMPATIBILITY -and ($OPTIONS | Where-Object { $_ -notin '-Compatibility', '-WhatIf' })) { throw 'Run -Compatibility on its own.' }
        if (@($PLUGINS, $RENDERER, $TOOLS | Where-Object { $_ }).Count -gt 1) { throw 'Run -Plugins, -Renderer and -Tools one after the other.' }
        if ($RECOMMENDED_EXTRAS -and ($PLUGINS -or $RENDERER -or $TOOLS)) { throw 'Run -RecommendedExtras without -Plugins, -Renderer and -Tools.' }
        if ($UNPACK_TO -and (-not $RENDERER -or ($OPTIONS | Where-Object { $_ -notin '-Renderer', '-UnpackTo', '-WhatIf' }))) { throw 'Use -UnpackTo together with -Renderer, and without other options.' }

        # The steps and the languages are also useful before the game is installed
        try { if (-not $UNPACK_TO) { $GAME_DIR = Resolve-GameDir } }
        catch {
            if (-not $STEPS -and -not $LANGUAGE) { throw }
            Write-LogWarning $_.Exception.Message
            $GAME_DIR = ''
        }
        $BACKUP_DIR = "${GAME_DIR}_removed\" + (Get-Date -Format 'yyyyMMdd-HHmmss-fff')
        $EXIT_CODE = Invoke-Run
    }
    catch {
        Write-Log (Get-Text 'ERROR: {0}' $_.Exception.Message) -ForegroundColor Red
        $EXIT_CODE = 2
    }
    finally {
        try { if (Test-Path -LiteralPath $DOWNLOAD_DIR) { Remove-Item -LiteralPath $DOWNLOAD_DIR -Recurse -Force -WhatIf:$false -Confirm:$false } }
        catch { Write-LogWarning (Get-Text 'Could not delete the temporary folder {0}: {1}' $DOWNLOAD_DIR $_.Exception.Message) }
    }
    # The steps have said this right after the cleanup
    if ($BACKUP_DIR -and -not $STEPS -and (Test-Path -LiteralPath $BACKUP_DIR)) { Write-Log (Get-Text 'Backup: {0}' $BACKUP_DIR) }
    if ($MENU -and -not $FROM_MENU) { $EXIT_CODE = Start-Menu $EXIT_CODE }
    return $EXIT_CODE
}
# Only as a file: in a remote run, exit would close the user's window.
if ($PSCommandPath) { exit $LASTEXITCODE }
