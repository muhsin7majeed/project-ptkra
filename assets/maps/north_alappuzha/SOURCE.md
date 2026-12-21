# Northern Alappuzha map data

`roads.json` is derived from **© OpenStreetMap contributors**, available under the [Open Database License 1.0](https://opendatacommons.org/licenses/odbl/1-0/). See [OpenStreetMap copyright and attribution](https://www.openstreetmap.org/copyright). This license notice applies to the map data, separate from the original game code and artwork.

Source: [OpenStreetMap API snapshot](https://api.openstreetmap.org/api/0.6/map.json?bbox=76.379,9.293,76.438,9.324), retrieved 2026-12-21. Way IDs and versions are listed in `roads.json`. To reproduce against the original snapshot, run `python tools/extract_northern_loop.py map.json assets/maps/north_alappuzha/roads.json` from the project root. An updated snapshot may have revised ways and need the extraction IDs checked.

The file selects the coast road from Thottappally Junction to Kumarakodi, the Kumarakodi Road crossing to Karuvatta High School Junction, and the mapped NH66 return. The real Kanakaalipalam–Kumarakodi Road supplies a local connector between the inland roads. Bridge heights, surface widths, map scale, and scenery are game design choices, not data measured on site.
