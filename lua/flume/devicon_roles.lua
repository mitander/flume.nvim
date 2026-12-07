-- nvim-web-devicons identities, independent of provider glyphs and upstream RGB.
local families = {
    blue = [[
        AdaBody AdaFile AdaSpecification Alpine ArcoLinux AzureCli Blueprint C Cantorrc Checkhealth Cobol
        Css Cts Dart Deepin Devuan Doc DockerIgnore Dockerfile Docx Dot Dropbox Elementary EslintIgnore
        Eslintrc Fedora FragmentShader GCode GPRBuildProject GarudaLinux GentooBuild GeometryShader Groovy
        Gv H Hexadecimal Huff Ical Icalendar Ics Ifb Ionic JWM KDEPlasma KDEglobals Kalgebrarc Kali Kdenlive
        KdenliveLayoutsrc Kdenliverc KiCad KiCadCache KiCadFootprintTable KiCadSymbolTable Kubuntu Less
        Logos Mageia Md5 Mts Nix NixOS Norg ObjectiveC Odin OpenGLShadingLanguage ParabolaGNULinuxLibre
        Prefab Prisma PsManifestfile PsScriptModulefile PsScriptfile Psb Psd Pxd Pxi Py Py.typed Pyc Pyd Pyi
        Pyo Pyw Pyx QubesOS R RobotsTxt Rproj Sha1 Sha224 Sha256 Sha384 Sha512 Slackware Solus SpecTs TFVars
        Tcl Terraform TestTs Thunderbird TrisquelGNULinux Tsx TypeScript TypeScriptDeclaration
        TypeScriptReactSpec TypeScriptReactTest UI Vagrantfile VertexShader Vlang Wasm WebGPUShadingLanguage
        Xaml XeroLinux Zorin awesome dwm
    ]],
    copper = [[
        Rlib Rs
    ]],
    cyan = [[
        ASM AdvancedAudioCoding Arch Arduino Artix AudioInterchangeFileFormat Bicep BicepParameters BigLinux
        CPlusPlus CPlusPlusModule ColdFusionScript ColdFusionTag Cp Cpp Cppm Cue Cxx Cxxm Db Diff Dump Elm
        FreeLosslessAudioCodec Fs Fsharp Fsi Fsscript Fsx Go GoMod GoSum GoWork Gradle GradleBuildScript
        GradleProperties GradleWrapperProperties GradleWrapperScript HTTP Hh Hpp Hxx Hypridle Hyprland
        Hyprlandd Hyprlock Hyprpaper Hyprsunset Ixx JavaScriptReactSpec JavaScriptReactTest Jsx KDEneon LXQt
        LibreOfficeWriter Localization M3u M3u8 MPEG4 MPEGAudioLayerIII Mdx MonkeysAudio Mpp
        ObjectiveCPlusPlus OggSpeexAudio OggVorbis OpusAudioFile PKGBUILD Parrot Patch Pl Pls Pm Pop_OS
        PulseCodeModulation Rmd SRCINFO Solidity Sql Tor Tumbleweed Typst WavPack WavPackCorrection
        WaveformAudioFile Webpack Windows WindowsMediaAudio XDPH XcLocalization Xfce
    ]],
    green = [[
        3DObjectFile APL Android Archcraft Asc AutoCADDwg AutoCADDxf Awk Bash BashProfile Bashrc Bat Bazel
        BazelBuild BazelWorkspace BoundaryRepresentation Bzl CMake CMakeLists Clojure ClojureC ClojureDart
        ClojureJS Codespell Conda Crdownload Csh Csv Download Edn Fdmdownload Feature Fish Fusion360 Gvimrc
        Ifc Ige Iges Igs IndexTheme Justfile Kbx Kdb Kdbx Ksh LibreOfficeCalc Liquid MATE Makefile Manjaro
        Mint NodeModules Nushell OrgMode Part Pub Qt Query RockyLinux Security Sh SketchUp SolidWorksAsm
        SolidWorksPrt SolveSpace Ste Step Stp Styl SystemVerilog Terminal Tex Tmux Torrent Twig VHDL VRML
        Verilog Vim Vimrc Void Vue Xls Xlsx Zsh Zshenv Zshprofile Zshrc apk cuda cudah node openSUSE
        postmarketOS
    ]],
    neutral = [[
        AUTHORS App Apple AppleScript Asmdef BSPWM Babelrc Backup Bin BitbucketPipelinesConfig Budgie
        BunLockfile Cache ClangConfig CodeOfConduct CommitlintConfig Conf Config Configuration Crystal Dconf
        Default Dll DsStore EditorConfig Elf EmbeddedOpenTypeFont Enlightenment Exe FIGletFontControl
        FIGletFontFormat Fennel Fluxbox FreeCADConfig GDScript GNOME GTK Gentoo GitAttributes GitConfig
        GitIgnore GitModules GitlabCI GodotProject GodotTextResource GodotTextScene GradleSettings
        HyperbolaGNULinuxLibre I18nConfig Image Img ImportConfiguration Info Ini Iso Json Json5 Jsonc Jsonl
        LXDE LXDEConfigFile LXLE LXQtConfigFile Lib LibrecadFontFile Linux LinuxKernelObject Lock Log
        MXLinux Markdown Md MixLock NextConfigCjs NextConfigJs NextConfigTs Nfo NobaraLinux NuxtConfig
        ObjectFile OpenTypeFont Out PNPMLock PNPMWorkspace PackageJson PackageLockJson PackedResource
        PlaywrightConfig PreCommitConfig PrettierConfig PrettierIgnore PrismaConfig PuppyLinux PyLintConfig
        Qtile Readme Sabayon Scheme SettingsJson SharedObject StaticLibraryArchive SvelteConfig TSConfig
        TailwindConfig TaskfileConfig Toml TrueTypeFont Txt Unity Vercel ViteConfig VitestConfig
        WebOpenFontFormat WranglerConfig Yaml Yml i3 river
    ]],
    orange = [[
        BinaryGLTF Blender Cinnamon Coffee CowsayFile Dunefile Ebook Epp Epub GIMP Gruntfile Haxe Hbs Htm
        Html Leap LibreOfficeImpress LocOS Ml Mli Mobi Mustache Notebook PNPMFile Platformio Pp Prolog
        PrusaSlicer Rss Sig Signature Sml Sublime Svelte SvelteMarkdown Swift TypoScript TypoScriptConfig
        TypoScriptSetup Ubuntu VLC VanillaOS Weston XInitrc XSettingsdConf Xauthority XcPlayground Xml
        XorgConf Xresources Xsession Xslt Xul Zig ZigObjectNotation
    ]],
    pink = [[
        3gp Asciinema Ass AudioVideoInterleave Centos Debian Gleam GraphQL Hurl Krita Kritadisplayrc Kritarc
        LibreOfficeFormula Lrc M4V MOV Material Mkv Mp4 Mpv OggMultiplex OggVideo RaspberryPiOS Sass Scss
        Srt Ssa StorybookJavaScript StorybookJsx StorybookMjs StorybookSvelte StorybookTsx
        StorybookTypeScript StorybookVue Sub Webm WindowsMediaVideo
    ]],
    purple = [[
        Avif Bmp BuildProps BuildTargets CSharpProject CrystalLinux Cs DesktopEntry Eex Elisp Endeavour Erl
        Ex Exs Favicon Fortran Gif HEIC Heex Hrl Hs Ico Jl Jpeg JpegXl Jpg Kotlin KotlinScript Leex Lhs Lua
        Luacheckrc Luau Luaurc Motoko Nano PackagesProps Php Png Procfile RazorPage Sln Slnx Suo Svg Svgz
        Tails Vala Vsix Webp
    ]],
    red = [[
        AOSC Almalinux Archlabs Astro Blade Brewfile ConfigRu D Drools Erb FreeBSD FreeCAD Gemfile Gemspec
        GitBlameIgnore GitCommit GitLogo Gulpfile Haml Illumos Jar Java Jenkins Magnet Mailmap Maven Mojo
        NPMIgnore NPMrc Pdf Ppt Pptx Racket Rake Rakefile Rb ReScript ReScriptInterface Redhat Scala
        ScalaScript Slim Xpi sbt xmonad
    ]],
    yellow = [[
        7z Ai BibTeX Bz Bz2 Bz3 Cjs Cson Ejs Env Guix Gz Js LabView LibreOfficeGraphics License Mjs Nim
        Nswag OpenBSD OpenSCAD Rar Rasi SpecJs Sway Templ Template TestJs Tgz Txz Webmanifest Xz Zip Zst
    ]],
}

local roles = {}
for family, names in pairs(families) do
    for name in names:gmatch("%S+") do
        roles[name] = "icon_" .. family
    end
end

return roles
