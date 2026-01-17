{
  description = "Kafka performance testing environment";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-utils.url = "github:numtide/flake-utils";
  };

  outputs = { self, nixpkgs, flake-utils }:
    flake-utils.lib.eachDefaultSystem (system:
      let
        pkgs = nixpkgs.legacyPackages.${system};
      in
      {
        devShells.default = pkgs.mkShell {
          buildInputs = with pkgs; [
            # Kafka
            apacheKafka

            # JMeter for load testing
            jmeter

            # iproute2 for tc (traffic control) command
            iproute2

            # Python for latency consumer and utilities
            (python3.withPackages (ps: with ps; [
              kafka-python-ng
            ]))
          ];

          shellHook = ''
            echo "Kafka performance testing environment loaded"
            echo "Available tools: kafka-*, jmeter, tc"
          '';
        };
      });
}
