let


  ace = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIFJV2u1tNpNISA0cxOZkKm4HS/FHlNmNL5TydjyIzIcp gus@ace";

  host_ace = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIPLW+ouf9A/n/q+w0E2jAOaSzTmwhloO/LhP8pG6AOIN root@ace";
  host_ten = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIDsJWALeAxvMKnWognYD72W3OMnjOi3QJHu7NxVlKbGy root@ten";
  host_king = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIHruib6bDBrELCUfrIuf9Fs4leLh5tWvc7pFiWn/Mar0 root@king";
  host_four = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIJW32Fx1UzEqmBwbO5nH4wesXEYZrGOt7OQmnlpo2rm3 root@four";
  host_queen = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAII2CRxh74mUBX91H4RGGC6Cl/Ys9WVU0FwEet9S02NK7 root@queen";
  host_jack1 = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAILxkI32NOtgvhpazE9C1ikdDCR4f8lD0AG4aKBJ310nt root@jack1";

  backup = "age1qsdc0wv3ly375ezlxqz8qxltutwdq6eakpwv9wzrrvhvnul7d30sum9vz4";

  users = [
    ace
  ];

  systems = [ host_ace host_ten host_jack1 host_king host_four ];

  mkSystem =
    dir: publicKeys: files:
    builtins.foldl' (
      acc: file:
      let
        filePrefix = if dir == null then "" else "${dir}/";
      in
      acc
      ++ [
        {
          name = "${filePrefix}${file}.age";
          value = {
            publicKeys = publicKeys;
          };
        }
      ]
    ) [ ] files;

  flatten = list: builtins.foldl' (acc: system: acc ++ system) [ ] list;
  mkSecrets = systems: builtins.listToAttrs (flatten systems);


  usersAndSystems = users ++ systems ++ [backup];
in
mkSecrets [
  (mkSystem "ace" usersAndSystems [
    "baikalEnvironment"
    "istCalendarEnv"
    "istSecretsEnv"
    "wireguardPrivateKey"

    "nebulaCert"
    "nebulaKey"
  ])

  (mkSystem null usersAndSystems [
    "homelabSshKey"
    "nebulaCA"
    "cloudflareDDNSToken"
  ])

  (mkSystem "jack1" [ host_jack1 ace ] [
    "nebulaCert"
    "nebulaKey"
  ])

  (mkSystem "ten" usersAndSystems [
    "nebulaCert"
    "nebulaKey"
    "tunnelCredentials"
    "monicaAppKey"

    # temp
    "triatloEnv"
    "githubAccessSshKey"
    "githubAccessKey"
  ])

  (mkSystem "king" [ host_king ace ] [
    "nebulaCert"
    "nebulaKey"
    # "wireguardPrivateKey"
  ])

  (mkSystem "four" [ host_four ace ] [
    "nebulaCert"
    "nebulaKey"
    "wifiPassword"
  ])

  (mkSystem "queen" [ host_queen ace ] [
    "iot"
  ])
] // {
  "baikal_password.age".publicKeys = usersAndSystems;
  "claudeapi.age".publicKeys = usersAndSystems;
  "baikalEnvironment.age".publicKeys = usersAndSystems;
  "ist-secrets-env.age".publicKeys = usersAndSystems;
  "istCalendarEnv.age".publicKeys = usersAndSystems;
  "istSecretsEnv.age".publicKeys = usersAndSystems;
  "istSshKey.age".publicKeys = usersAndSystems;
  "homelabSshKey.age".publicKeys = usersAndSystems;
  "tenCloudflaredTunnelCredentials.age".publicKeys = usersAndSystems;
}
