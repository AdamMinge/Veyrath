# Third-party addons

Unmodified copies of upstream releases, installed by `tools/vendor-addons.sh`. **Do not edit them.** `make lint` fails when they differ from the pinned commits. Godot maintains the `*.import` files, so those may differ.

| Addon | Version | Commit | License | Purpose |
|---|---|---|---|---|
| [GECS](https://github.com/csprance/gecs) by Quantum Tangent Games | 9.3.4 | `8d2d2b2` | [CC0 1.0](gecs/LICENSE) | Entity component system |
| [GUT](https://github.com/bitwes/Gut) by Tom "Butch" Wesley | 9.7.1 | `aeb5d4f` | [MIT](gut/LICENSE.md) | Test framework, development only |

GECS's `tests/` directory is left out, as in its own release packages: those tests need another test framework.

To upgrade, change the version and commit in `tools/versions.env`, run `tools/vendor-addons.sh`, update this table and run all tests.
