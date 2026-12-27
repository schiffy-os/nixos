{ pkgs, inputs }:
let
  addon = pkgs.runCommand "wow-addon-fixture" {} ''
    mkdir -p "$out/Details" "$out/Questie"
    printf new > "$out/Details/version"
  '';
  bundle = import ../../../config/pkgs/gaming/wow/bundle.nix { inherit pkgs; addons = [ addon ]; };
  duplicate = import ../../../config/pkgs/gaming/wow/bundle.nix { inherit pkgs; addons = [ addon addon ]; };
  legacy = pkgs.runCommand "wow-forever-addons" {} ''
    mkdir -p "$out/Details"
    printf old > "$out/Details/version"
  '';
  options = import ./options.nix { inherit pkgs inputs; };
  addonPackages = import ../../../config/pkgs/gaming/wow/addons.nix { inherit pkgs; overrides = import ../../../config/pkgs/gaming/wow/overrides.nix; };
  inherit (addonPackages) consolePort flareUI foreverFadeChat;
  tools = import ../../../config/pkgs/gaming/wow/package.nix { inherit pkgs inputs; };
  programs = (inputs.btrc.lib.buildPackage pkgs) {
    name = "wow-lock-contract-tests";
    src = (import ../../lib/test-source.nix { inherit pkgs inputs; }) {
      root = ../../..;
      fileset = pkgs.lib.fileset.unions [
        ../../../config/pkgs/gaming/wow/btrc.toml
        ../../../config/pkgs/gaming/wow/Lock.btrc
        ../../../config/pkgs/gaming/wow/Install.btrc
        ../../../config/pkgs/gaming/wow/Settings.btrc
        ../../../config/pkgs/gaming/wow/bin
        ../../../config/lib/support
        ./bin
      ];
    };
    packages = {
      wow-addons-lock = "config/pkgs/gaming/wow/bin/lock";
      wow-lock-tests = "tests/gaming/wow/bin/lock-tests";
      wow-refresh-tests = "tests/gaming/wow/bin/refresh-tests";
      wow-refresh-fixture = "tests/gaming/wow/bin/refresh-fixture";
      wow-install-tests = "tests/gaming/wow/bin/install-tests";
      wow-settings-tests = "tests/gaming/wow/bin/settings-tests";
    };
  };
in assert options; pkgs.runCommand "wow-contract-check" { nativeBuildInputs = [ pkgs.coreutils pkgs.zip ]; } ''
  ${pkgs.lua5_1}/bin/lua ${./KeyboardInputTests.lua} ${consolePort}/ConsolePort_Keyboard/Core/Observer.lua
  ${pkgs.lua5_1}/bin/luac -p ${flareUI}/FlareUI/Modules/Auras.lua ${flareUI}/FlareUI/Modules/UnitFrames.lua ${flareUI}/FlareUI/Modules/UnitFramesRing.lua ${foreverFadeChat}/ForeverFadeChat/ForeverFadeChat.lua
  grep -q 'pos.anchor == "playerHealth"' ${flareUI}/FlareUI/Modules/Auras.lua
  grep -q 'C_Timer.After(0, function() ApplyPosition("buffs") end)' ${flareUI}/FlareUI/Modules/Auras.lua
  ${pkgs.lua5_1}/bin/lua ${./ControllerTargetingTests.lua} ${../../../config/pkgs/gaming/wow/controller-targeting.lua}
  ${pkgs.lua5_1}/bin/lua ${./DisplayLayoutTests.lua} ${../../../config/pkgs/gaming/wow/display-layout.lua}
  ${pkgs.lua5_1}/bin/lua ${./ProfileReloadTests.lua} ${../../../config/pkgs/gaming/wow/display-layout.lua}
  ${pkgs.lua5_1}/bin/lua ${./LayoutGeometryTests.lua} ${../../../config/pkgs/gaming/wow/settings/SavedVariables/FlareUI.lua}
  ${programs}/bin/wow-lock-tests
  ${programs}/bin/wow-refresh-tests ${programs}/bin/wow-addons-lock ${programs}/bin/wow-refresh-fixture
  ${programs}/bin/wow-install-tests ${tools}/bin/wow-addons-install ${bundle} ${legacy}
  ${programs}/bin/wow-settings-tests ${tools}/bin/wow-settings
  if out="$TMPDIR/duplicate" bash -e ${pkgs.writeText "duplicate-addons.sh" duplicate.buildCommand}; then
    echo "Duplicate addon directories must fail the bundle build" >&2
    exit 1
  fi
  touch "$out"
''
