{ lib, fetchPypi, fetchurl, python3Packages, }:

let
  inherit (python3Packages) buildPythonApplication buildPythonPackage;

  python-reapy = buildPythonPackage (finalAttrs: {
    pname = "python-reapy";
    version = "0.10.0";
    format = "setuptools";

    src = fetchPypi {
      inherit (finalAttrs) pname version;
      hash = "sha256-/xpwHIf6Griqdt01KLbQPjrbfzc4jlNTiQKVMkOu9jQ=";
    };

    dependencies = with python3Packages; [ psutil typing-extensions ];

    # Python 3.14's ConfigParser checks its UNNAMED_SECTION sentinel with
    # `in self._sections`; CaseInsensitiveDict.__contains__ calls .lower() on it.
    postPatch = ''
      substituteInPlace reapy/config/config.py \
        --replace-fail 'return key.lower() in self._dict' \
                       'return isinstance(key, str) and key.lower() in self._dict'
    '';

    # sdist ships no tests
    doCheck = false;

    meta = {
      description = "Pythonic wrapper for REAPER's ReaScript Python API";
      homepage = "https://github.com/RomeoDespres/reapy";
      license = lib.licenses.mit;
    };
  });

  pyloudnorm = buildPythonPackage (finalAttrs: {
    pname = "pyloudnorm";
    version = "0.2.0";
    pyproject = true;

    src = fetchPypi {
      inherit (finalAttrs) pname version;
      hash = "sha256-i/WXZY6k4ZdcJ1rfSQ9t61Np6kCfKQH5OZFe+ktoGxY=";
    };

    build-system = with python3Packages; [ setuptools wheel ];

    dependencies = with python3Packages; [ numpy scipy ];

    doCheck = false;

    meta = {
      description =
        "Implementation of ITU-R BS.1770-4 loudness algorithm in Python";
      homepage = "https://github.com/csteinmetz1/pyloudnorm";
      license = lib.licenses.mit;
    };
  });
in buildPythonApplication (finalAttrs: {
  pname = "reaper-mcp-server";
  version = "0.4.0";
  pyproject = true;

  # Upstream's sdist filename uses underscores, which fetchPypi does not guess.
  src = fetchurl {
    url =
      "https://files.pythonhosted.org/packages/05/4d/de7f0fa5a6f1752d0a0b72365700e48884f31b76d5b262a2303382521962/reaper_mcp_server-0.4.0.tar.gz";
    hash = "sha256-ipbqi2ArrlDDp9a93qNY6LovbhHRlbkLfCYWsY16/VU=";
  };

  build-system = with python3Packages; [ hatchling ];

  dependencies = with python3Packages; [
    librosa
    mcp
    numpy
    soundfile
    pyloudnorm
    python-reapy
  ];

  # Upstream tests exercise a fake REAPER; they are not needed for packaging.
  doCheck = false;

  # REAPER's embedded Python has no access to this wrapper's site paths.
  # Deploy this launcher to REAPER's resource scripts directory.
  postInstall = ''
    mkdir -p "$out/share/reaper"
    cat > "$out/share/reaper/activate_reapy_server.py" <<'EOF'
    import runpy
    import sys

    sys.path[:0] = [
        "${python-reapy}/${python3Packages.python.sitePackages}",
        "${python3Packages.psutil}/${python3Packages.python.sitePackages}",
    ]
    runpy.run_module("reapy.reascripts.activate_reapy_server", run_name="__main__")
    EOF
  '';

  meta = {
    description = "MCP server for controlling REAPER DAW with AI agents";
    homepage = "https://github.com/bonfire-systems/reaper-mcp";
    license = lib.licenses.mit;
    mainProgram = "reaper-mcp-server";
  };
})
