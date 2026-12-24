# Museum Heist Asset Guide

## Analysis summary

Museum Heist uses a mix of museum-specific assets from the existing ISG Museum map and lightweight map-local props. Industrial, laboratory, and military assets were reviewed but excluded because they would weaken the exhibition identity.

| Source | Assets considered | Museum Heist selection |
|---|---|---|
| `maps/isg_museum/assets/models/exhibits/` | Glass display case, pocket watch, modern abstract bust | Selected: modern abstract bust and small museum display case. |
| `maps/isg_museum/assets/models/characters/low_poly_security_guard/` | Rigged security-guard character with uniforms, 4776 triangles, Mixamo-derived idle/walk/run clips | Selected: copied as Museum-local guard rig and used as the visual body for all five Museum guards. |
| `maps/isg_museum/assets/models/furniture/` | Metal office desk, wooden display shelves, dining chair | Selected: metal desk and wooden display shelves for reception/archive zones. |
| `maps/isg_museum/assets/models/lighting/` | Modern ceiling lamp, desk lamp and industrial lamp | Selected: modern ceiling lamp for exhibition lighting accents. |
| `maps/isg_museum/assets/models/vegetation/` | Potted plants and shrubs | Selected: potted-plant model for lobby entrances. |
| `maps/isg_museum/assets/models/security/power_box_01/` | Security control hardware | Reviewed for security-zone detail; visual-only camera props use a lighter Museum-specific shell to avoid changing camera gameplay. |
| `maps/isg_museum/assets/images/artworks/` | Turner Venice public-domain artwork | Selected: repainting for the west gallery. |
| `maps/isg_museum/assets/materials/presets/` | Marble, dark wood, plaster, stone, metal | Selected: marble and dark-wood presets, copied with their textures. |
| `maps/isg_museum/assets/models/frames/` | Fancy, hanging, and standing picture frames | Not copied; existing museum scene framing is retained to avoid extra collision and model scale work. |
| `maps/isg_museum/assets/models/architecture/` | Gothic structures and balustrades | Suitable, but no copy was needed for this pass; local columns/dividers preserve navigation clearances. |
| `maps/library/assets/` | Furniture, Kenney models, terrazzo/plaster/wood surface assets | Furniture is already available as library dependencies; selected only shared/referenced reuse was preferred over duplication. Surface assets remain map-local to Library. |
| `maps/intelligence/assets/` | Archive racks, lamps, lockers, crates, military models | Rejected for the public gallery. Existing Museum archive shelves and simple security equipment fit better. |

## Integrated assets

### Exhibition expansion

- Five wall-mounted works in `scenes/museum_wings.tscn`: a Turner Venice image, low-poly abstract paintings, and a landscape composition arranged as a Historical Gallery diptych and an Ancient Gallery triptych. The frames share a consistent size, hang with their centers at 1.9 m, and have no collision.
- `assets/props/classical_lyran_sculpture.tscn` reuses the Canova Terpsichore GLB from `maps/isg_museum/assets/models/exhibits/terpsichore_lyran/`. The source asset remains unmodified. A Museum-local exhibit label identifies the sculpture and attribution. The model is visual-only.
- `MuseumWings/AncientDisplayCase/AncientPocketWatch` reuses the pocket watch glTF and its existing textures from `maps/isg_museum/assets/models/exhibits/pocket_watch/`, scaled for the existing case interior. It adds no collision; the parent display case retains its existing collision and navmesh carve. The source model is CC0-1.0 (Poly Haven).
- The reused sculpture remains under its source asset's CC BY-SA 4.0 terms. Keep the adjacent source/license records in ISG Museum intact when editing or replacing the resource.

### Models

- `assets/models/exhibits/modern_abstract_bust/modern-abstract-bust.glb`
- [Small Museum Display Case](../../shared/assets/models/museum/small_museum_display_case/README.md) and its three textures are shared with ISG Museum. Keep the GLB, extracted PNGs, import settings, and attribution together.

The model wrapper for the bust is `assets/props/real_modern_bust.tscn`. It keeps explicit sculpture collision and a navigation obstacle while the imported mesh supplies bronze-and-marble museum detail.

The reusable display-case wrapper is `assets/props/reused_display_case.tscn`. It replaces the GalleryDisplayCase visual while retaining a fixed case footprint, hiding-cover group, carved navigation footprint, and display light.

### Guards

All five existing Museum guard instances now use `scenes/npc/museum_guard.tscn`, preserving the shared `Guard` controller, collision capsule, vision, hearing, navigation agent, patrol-route exports, detection and chase behavior. The visual is a Museum-local copy of the ISG Museum low-poly security guard rig and Mixamo-derived animation library.

The guard presentation script is separate from `Guard` movement logic. It reads the rig's `AnimationPlayer`, selecting `idle` for stationary patrol/investigate states, `walk` for patrol and movement, and `run` for chase movement. The clips are the existing 65-bone Mixamo-derived clips already used by ISG Museum.

### Artwork

- `assets/textures/artworks/turner_venice/turner_venice_original.jpg`

`assets/props/turner_venice_painting.tscn` applies the public-domain Turner image to the west gallery frame. It is attached to the museum scene through `museum_heist.tscn` and remains non-colliding.

### Materials and textures

- `assets/materials/presets/marble.tres`
- `assets/materials/presets/dark_wood.tres`
- `assets/textures/marble/`
- `assets/textures/wood/`

The marble preset is used for the indoor ground and exterior landing. The dark-wood preset is retained in the Museum asset directory for future reception, frame, and furniture work. Textures and presets use Museum-local resource paths only.

## Directory organization

```text
assets/
├── models/
│   ├── characters/security_guard/
│   ├── furniture/
│   │   ├── metal_office_desk/
│   │   └── wooden_display_shelves/
│   ├── lighting/ceiling_lamp/
│   ├── props/
│   │   ├── potted_plant/
│   │   └── power_box/
│   └── exhibits/
│       └── modern_abstract_bust/
├── animations/security_guard/
├── materials/presets/
├── textures/
│   ├── artworks/turner_venice/
│   ├── marble/
│   └── wood/
└── props/
    ├── real_modern_bust.tscn
    ├── metal_office_desk.tscn
    ├── wooden_display_shelves.tscn
    ├── potted_plant.tscn
    ├── ceiling_lamp.tscn
    ├── visual_security_camera.tscn
    ├── reused_display_case.tscn
    └── turner_venice_painting.tscn
```

## Technical considerations

- Preserved gameplay nodes and objective positions.
- The reused bust and display case keep StaticBody3D collision separate from visual meshes.
- Display-case navigation is carved through `NavigationObstacle3D`; the Museum navmesh should be rebuilt after significant wrapper or footprint changes.
- Imported artwork and models contain no interactable or objective behavior.
- Wall paintings and the Canova sculpture add no collision or navigation obstacle; this art-only placement does not require a navmesh rebake.
- Do not increase display-case scale or move wrapper positions beyond the existing regression-tested gallery footprint.

## Licenses and attribution

- Modern abstract bust: CC0-1.0, Innerscene.
- Turner artwork: public domain / CC0-1.0, The Metropolitan Museum of Art.
- Small museum display case: CC BY 4.0, Charlotte Kimberly Andreassen. Source, license, and attribution records are kept beside the copied GLB.
- Low-poly security guard: CC BY 4.0, Jose Manuel. Source and Mixamo attribution records are retained in the Museum-local character asset folder.
