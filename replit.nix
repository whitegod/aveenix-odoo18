{ pkgs }: {
  deps = [
    pkgs.python310Full
    pkgs.python310Packages.pip
    pkgs.postgresql
    pkgs.git
    pkgs.openssh
    pkgs.bash
    pkgs.curl
    pkgs.wget
    pkgs.nodejs-18_x
    pkgs.nodePackages.npm
  ];
  
  env = {
    PYTHON_LD_LIBRARY_PATH = pkgs.lib.makeLibraryPath [
      pkgs.stdenv.cc.cc.lib
      pkgs.zlib
      pkgs.libxml2
      pkgs.libxslt
      pkgs.libjpeg
    ];
  };
}

