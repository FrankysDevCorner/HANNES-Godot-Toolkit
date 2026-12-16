# Possible future work

R2 focuses on native import, workflow, progress and dimension adjustment. R3 is a presentation-only refinement of the R2 workflow. Feature freeze is active; these longer-term ideas have no implementation or release commitment.

- Nature Toolkit could place grass, trees and rocks with MultiMesh, masks, elevation, slope and repeatable seeds.
- World Building could use region metadata for water, rivers, roads and buildings.
- Game Ready could address chunks, LOD, navigation and peak memory.

## Exchange proposal for review

Start with an optional versioned JSON sidecar beside an unchanged GLB. This avoids dependence on whether an importer keeps glTF extras. Record a GLB SHA-256, sample count, metre scale, world origin, X/Z directions, row origin, pixel-centre convention and an explicit UV-to-ground transform. Reference lossless single-channel PNG masks by relative path, dimensions, digest, semantic name and range. Treat them as linear data without sRGB conversion, lossy compression or mip-dependent thresholds.

Validate paths against the asset folder, bound decoded sizes and reject mismatched hashes or unsupported versions before using the data. A four-corner reference pattern plus an asymmetric road should catch mirroring and offsets at different resolutions. Compare a sidecar with glTF extras only after testing Godot reimport and relocation. Plain GLB must keep working. No changes were made to HANNES.
