# NETJACKER sprite style guide

Read this before generating or editing any sprite, texture, or character image.

## Look

- Cyberpunk. Not dark fantasy.
- 2D art used in a 3D world, like Hades.
- Strong silhouette. Readable at gameplay size.
- Same camera as the game: fixed, looking down at an angle. Do not draw a flat top-down icon or a side-view portrait unless the asset is UI.

## Lighting rule

Game lights own the lighting. The image must not contain lighting.

Required:
- Base colour only. Local colour of metal, cloth, and parts.
- Dark metal stays dark. Unlit means no painted light. It does not mean pale grey.
- No painted highlight, rim light, cast shadow, ambient occlusion, or shiny reflection.
- No dark side and no bright side.
- Glow is separate. Eyes, lamps, and energy strips may be bright. Nothing else emits light.
- Transparent background. No floor shadow in the sprite.
- The colour image still stays unlit. Shine comes from the game lights.

## Surface maps

Required for metal characters, and for metal doors and props:

- One normal map per colour image. Same size, same silhouette, same direction. Import it as a normal map.
- One emission map per colour image. Only the glow parts are painted. The rest is transparent.
- The game draws the colour image as albedo on a metal material: metallic, roughness, and the normal map.
- The emission map is a separate unshaded layer. It does not light the metal.
- Do not paint highlights, reflections, or shadows into the colour image, the normal map, or the emission map.

Reject an image if the metal already looks lit.

## Characters and enemies

- Walk uses 8 directions.
- Draw 5: north, north-east, east, south-east, south.
- East-side drawings face right. A front view is not an east, south-east, or north-east drawing.
- West, south-west, and north-west are the east-side drawings flipped.
- 16 directions only if the user asks.
- Keep the same proportions, colours, and silhouette across every direction and animation frame.
- Walk, charge, jump, and death must be the same character.

## Rooms and props

- Do not paint a whole room as one picture.
- Floor, wall, and prop art must tile or fit the 3D pieces.
- Collision follows the room layout, not the painted image.
- A doorway is a hole in the wall, with jambs, a lintel, and a door. Do not delete the wall.

## Check before accepting

1. Setting is cyberpunk.
2. No painted lighting on materials.
3. Glow only on parts that should emit light.
4. Direction set is complete, with flips noted.
5. Silhouette is readable.
6. Metal assets have a matching normal map and emission map.
7. The colour image, normal map, and emission map contain no painted lighting.
