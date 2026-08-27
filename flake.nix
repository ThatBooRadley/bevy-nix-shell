{
  description = "Bevy dev shell";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    flake-compat.url = "https://flakehub.com/f/edolstra/flake-compat/1.tar.gz";
  };

  outputs =
    {
      nixpkgs,
      fenix,
      ...
    }:
    let
      pkgs = nixpkgs.legacyPackages."x86_64-linux";
      runtime = with pkgs; [
        clang
        alsa-lib
        udev
        libXcursor
        libXi
        libXrandr
        libX11
        vulkan-loader
        libxkbcommon
        wayland
      ];
      fenix_pkgs = [
        (
          with fenix.packages."x86_64-linux";
          with stable;
          combine [
            rustc
            cargo
            llvm-tools-preview
            targets.x86_64-unknown-linux-gnu.stable.rust-std
            rust-analyzer
            clippy
          ]
        )
      ];
    in
    {

      devShells."x86_64-linux".default = pkgs.mkShellNoCC {
        nativeBuildInputs = with pkgs; [ pkg-config ];
        buildInputs =
          with pkgs;
          [
            clang
            mold
          ]
          ++ runtime
          ++ fenix_pkgs;

        #adds mold to the compile system
        RUSTFLAGS = [
          "-Clink-arg=-fuse-ld=mold"
          "-Clink-arg=-lxkbcommon"
        ];

        #sets clang as the linker (for mold)
        #CARGO_TARGET_X86_64_UNKNOWN_LINUX_GNU_LINKER = "clang";

        #puts .cargo/ folder in the directory above
        CARGO_HOME = "../.cargo/";

        LD_LIBRARY_PATH = "${pkgs.lib.makeLibraryPath runtime}:$LD_LIBRARY_PATH";
        LIBCLANG_PATH = "${pkgs.llvmPackages_latest.libclang.lib}/lib";
      };
    };
}
