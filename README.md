# dynamicxperts/bootstrap

Public, **secret-free** entry point for provisioning a SudoSelf **S1 node**
(Mac Mini M4 Pro ⇄ DGX Spark). On a fresh Mac (the only hand-run command):

```bash
curl -fsSL https://raw.githubusercontent.com/dynamicxperts/bootstrap/main/seed.sh | bash
```

High-trust variant (verify integrity first):

```bash
curl -fsSL https://raw.githubusercontent.com/dynamicxperts/bootstrap/main/seed.sh -o /tmp/seed.sh
shasum -a 256 /tmp/seed.sh   # expect: 664a5a2cbf3af0c39cc54c9741084653e71786b8492272f8fa3e3cf1114649a3
bash /tmp/seed.sh
```

`seed.sh` carries **no credentials** and clones **no private source by itself**:
it installs the toolchain, runs GitHub **device-flow** auth (token → macOS keychain,
nothing typed/pasted/in shell history), then clones the **private** repo
`dynamicxperts/sudoself` (gated behind GitHub SSO auth) and hands off to its
`scripts/node-bootstrap/bootstrap-s1-node.sh`. The approving account must be
SSO-authorized for `dynamicxperts` with read on `dynamicxperts/sudoself`.
