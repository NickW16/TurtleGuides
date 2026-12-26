# TurtleGuides

Leveling guide addon for Turtle WoW. Two packages are built from this repo: Classic (1.12.1 / 11200) and Forever (OctoWoW 16001). See [Dependencies](docs/DEPENDENCIES.md) for client-specific requirements and optional data sources.

## Preview

![TurtleGuides guide window](docs/preview.png)

## Guide syntax

The parser supports the common RXP-style guide syntax: `.goto`, `.accept`, `.complete`, `.turnin`, `>>` notes, and color tokens. Bundled routes are adapted from RestedXP's free classic guides (RXPGuides, CC BY-NC-SA 4.0) and are shared under that same license. See `THIRD_PARTY_LICENSES.txt`. You can use your own guide files, or licensed guides you already have locally, with the same syntax.

## Install

Download the package for your client from the release assets:

- `TurtleGuides-Classic-*` for 1.12.1.
- `TurtleGuides-Forever-*` for OctoWoW Forever (16001).

Copy the `TurtleGuides` folder from the package into your `Interface\AddOns` directory.

## Development

Tool versions are pinned in `mise.toml`.

```sh
mise install
mise run check
```

See [Architecture](docs/ARCHITECTURE.md) for the runtime model and package layout, [Dependencies](docs/DEPENDENCIES.md) for required add-ons, [Waypoints](docs/WAYPOINTS.md) for map-coordinate caveats, and [Contributing](CONTRIBUTING.md) for conventions.

## License

Addon code is GPL-3.0-only. Bundled guide data derived from RXPGuides is CC BY-NC-SA 4.0. Copyright (C) 2026 NickW16 and Vittv. See `LICENSE`, `NOTICE`, and `THIRD_PARTY_LICENSES.txt`.
